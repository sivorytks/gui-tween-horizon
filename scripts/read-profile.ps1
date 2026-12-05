param([Parameter(Mandatory)][string[]]$Path)
# Read local Horizon .hzperf captures using the pinned v1 field numbers.
$ErrorActionPreference = 'Stop'
if (-not ('TweenPerf' -as [type])) {
Add-Type @'
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;

public static class TweenPerf {
    static ulong Varint(Stream s) {
        ulong value = 0;
        for (int shift = 0; shift < 64; shift += 7) {
            int b = s.ReadByte();
            if (b < 0) throw new EndOfStreamException();
            value |= (ulong)(b & 127) << shift;
            if (b < 128) return value;
        }
        throw new InvalidDataException("Invalid varint");
    }

    public sealed class Message {
        readonly Dictionary<int,List<object>> fields = new Dictionary<int,List<object>>();
        public Message(Stream s) {
            var r = new BinaryReader(s);
            while (s.Position < s.Length) {
                ulong tag = Varint(s);
                int number = (int)(tag >> 3);
                object value;
                switch ((int)(tag & 7)) {
                case 0: value = Varint(s); break;
                case 1: value = r.ReadDouble(); break;
                case 2: value = r.ReadBytes(checked((int)Varint(s))); break;
                case 5: value = r.ReadSingle(); break;
                default: throw new InvalidDataException("Unknown wire type");
                }
                List<object> list;
                if (!fields.TryGetValue(number, out list)) fields[number] = list = new List<object>();
                list.Add(value);
            }
        }
        public List<Message> Messages(int key) {
            var result = new List<Message>();
            List<object> list;
            if (fields.TryGetValue(key, out list))
                foreach (var value in list) result.Add(new Message(new MemoryStream((byte[])value)));
            return result;
        }
        public double Number(int key) {
            List<object> list;
            return fields.TryGetValue(key, out list) ? Convert.ToDouble(list[0]) : 0;
        }
        public string Text(int key) {
            List<object> list;
            return fields.TryGetValue(key, out list) ? Encoding.UTF8.GetString((byte[])list[0]) : "";
        }
        public List<ulong> Packed(int key) {
            var result = new List<ulong>();
            List<object> list;
            if (!fields.TryGetValue(key, out list)) return result;
            foreach (var value in list) {
                var bytes = value as byte[];
                if (bytes == null) { result.Add((ulong)value); continue; }
                using (var stream = new MemoryStream(bytes))
                    while (stream.Position < stream.Length) result.Add(Varint(stream));
            }
            return result;
        }
    }

    public static Message Read(string path) {
        using (var file = File.OpenRead(path))
        using (var gz = new GZipStream(file, CompressionMode.Decompress))
        using (var output = new MemoryStream()) {
            gz.CopyTo(output);
            output.Position = 0;
            return new Message(output);
        }
    }
}
'@
}
foreach ($file in $Path) {
    $capture = [TweenPerf]::Read((Resolve-Path -LiteralPath $file).Path)
    $symbols = @{}
    foreach ($symbol in $capture.Messages(3)) { $symbols[[int]$symbol.Number(2)] = $symbol.Text(3) }
    $process = @($capture.Messages(9) | Where-Object { $_.Number(1) -eq 1 })
    $cpuCores = ($process | ForEach-Object {$_.Number(15)} | Measure-Object -Average).Average
    foreach ($summary in $capture.Messages(16)) {
        $frames = $summary.Number(4)
        if ($summary.Number(3) -ne 2 -or $frames -le 0) { continue }
        $spans = $summary.Messages(5) | ForEach-Object {
            [pscustomobject]@{ Name = $symbols[[int]$_.Number(1)]; CpuMsPerFrame = [math]::Round($_.Number(5) / $frames, 3) }
        } | Sort-Object CpuMsPerFrame -Descending | Select-Object -First 12
        [pscustomobject]@{ File = Split-Path $file -Leaf; Frames = $frames; ProcessCores = [math]::Round($cpuCores, 2)
            RenderCpuMsPerFrame = [math]::Round($summary.Number(9) / $frames, 3)
            Spans = @($spans) } | ConvertTo-Json -Compress -Depth 4
    }
    foreach ($profile in $capture.Messages(18)) {
        $function = $profile.Messages(6)[0].Packed(1)
        $node = $profile.Messages(7)[0].Packed(2)
        $weights = $profile.Messages(9)[0]
        $counts = $weights.Packed(8); $nodes = $weights.Packed(1)
        $leaf = @{}
        for ($i = 0; $i -lt $counts.Count; $i++) {
            $name = $symbols[[int]$function[[int]$node[[int]$nodes[$i]]]]
            if (!$name) { $name = '<unresolved>' }
            $leaf[$name] += $counts[$i]
        }
        [pscustomobject]@{ File = Split-Path $file -Leaf; Samples = ($counts | Measure-Object -Sum).Sum
            TopLeaves = @($leaf.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 Name,Value) } |
            ConvertTo-Json -Compress -Depth 4
    }
    foreach ($warning in $capture.Messages(8)) { Write-Warning "Horizon capture warning $($warning.Number(3))." }
}
