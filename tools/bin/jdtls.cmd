@echo off
rem Launches Eclipse JDT LS (project-local) on the JDK 25 bundled with Prism Launcher (read-only reuse).
setlocal
set "HERE=%~dp0"
set "JDTLS=%HERE%..\jdtls"
set "JAVA_EXE=C:\Users\admin\AppData\Roaming\PrismLauncher\java\java-runtime-epsilon\bin\java.exe"
set "DATA=%HERE%..\jdtls-data"
for %%F in ("%JDTLS%\plugins\org.eclipse.equinox.launcher_*.jar") do set "LAUNCHER=%%F"
if /I "%~1"=="-data" (set "EXTRA=") else (set "EXTRA=-data "%DATA%"")
"%JAVA_EXE%" -Declipse.application=org.eclipse.jdt.ls.core.id1 -Dosgi.bundles.defaultStartLevel=4 -Declipse.product=org.eclipse.jdt.ls.core.product -Dlog.level=WARNING -Xmx1G --add-modules=ALL-SYSTEM --add-opens java.base/java.util=ALL-UNNAMED --add-opens java.base/java.lang=ALL-UNNAMED -jar "%LAUNCHER%" -configuration "%JDTLS%\config_win" %EXTRA% %*
