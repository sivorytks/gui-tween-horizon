// SPDX-License-Identifier: MIT
// Test-only NeoForge fixture. Compile into the isolated Java reference profile.
package guitween.reference;

import java.nio.file.Files;
import java.nio.file.Path;
import net.minecraft.client.Minecraft;
import net.minecraft.client.KeyMapping;
import net.minecraft.client.Screenshot;
import net.minecraft.client.gui.screens.ChatScreen;
import net.minecraft.client.gui.screens.inventory.InventoryScreen;
import net.minecraft.client.input.KeyEvent;
import net.minecraft.client.input.MouseButtonInfo;
import net.minecraft.world.inventory.ContainerInput;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import net.neoforged.fml.common.Mod;
import net.neoforged.neoforge.client.event.RenderFrameEvent;
import net.neoforged.neoforge.common.NeoForge;

@Mod("tween_reference_capture")
public final class ReferenceCapture {
    private static final Path OUTPUT = Path.of("frames");
    private static final String SCENARIO = System.getProperty("guitween.reference", "items");
    private long started;
    private int phase;
    private int frame;
    private long nextCapture;
    private boolean pressed;

    public ReferenceCapture() {
        NeoForge.EVENT_BUS.addListener(this::afterFrame);
    }

    private void afterFrame(RenderFrameEvent.Post event) {
        Minecraft game = Minecraft.getInstance();
        if (!SCENARIO.equals("items")) {
            runSequence(game, System.nanoTime());
            return;
        }
        if (game.player == null || phase == 7) return;
        long now = System.nanoTime();
        if (phase == 0) {
            if (started == 0) {
                started = now;
                game.player.connection.sendCommand("gamemode survival");
                game.player.connection.sendCommand("item replace entity @s hotbar.0 with minecraft:chest 2");
            }
            if (now - started < 1_000_000_000L) return;
            if (!game.player.getInventory().getItem(0).is(Items.CHEST)) {
                game.player.getInventory().setItem(0, new ItemStack(Items.CHEST, 2));
            }
            InventoryScreen inventory = new InventoryScreen(game.player);
            game.setScreenAndShow(inventory);
            point(game, inventory.getLeftPos() - 8, inventory.getTopPos() + 149);
            begin(now);
            return;
        }
        if (!(game.gui.screen() instanceof InventoryScreen inventory)) return;
        int x = inventory.getLeftPos() + 16;
        int y = inventory.getTopPos() + 149;
        long elapsed = (now - started) / 1_000_000L;
        if (phase == 1 && elapsed >= 600) {
            capture(game, "baseline", elapsed);
            point(game, x, y);
            begin(now);
        } else if (phase == 2) {
            capture(game, "hover", elapsed);
            if (elapsed >= 420) {
                button(game, true);
                begin(now);
            }
        } else if (phase == 3) {
            capture(game, "pickup", elapsed);
            if (pressed) button(game, false);
            if (elapsed >= 350) {
                if (inventory.getMenu().getCarried().isEmpty()) {
                    throw new IllegalStateException("Java fixture did not pick up the chest stack");
                }
                point(game, x + 40, y - 22);
                begin(now);
            }
        } else if (phase == 4) {
            capture(game, "drag", elapsed);
            if (elapsed >= 600) {
                button(game, true);
                begin(now);
            }
        } else if (phase == 5) {
            capture(game, "placed", elapsed);
            if (pressed) button(game, false);
            if (elapsed >= 450) {
                if (!inventory.getMenu().getCarried().isEmpty()) {
                    throw new IllegalStateException("Java fixture did not place the chest stack");
                }
                begin(now);
            }
        } else if (phase == 6 && elapsed >= 450) {
            phase = 7;
            game.stop();
        }
    }

    private record Step(String name, long duration, java.util.function.Consumer<Minecraft> action) {}

    private static Step command(String name, long duration, String command) {
        return new Step(name, duration, game -> game.player.connection.sendCommand(command));
    }

    // HUD and overlay runs look straight up at a clear noon sky so every element is measured over a flat background.
    private static void skyView(Minecraft game) {
        for (String line : new String[] {"gamemode survival", "time set noon", "weather clear"}) game.player.connection.sendCommand(line);
        game.player.setXRot(-90f);
    }

    private final Step[] hud = {
        new Step("", 1500, game -> {
            skyView(game);
            for (String line : new String[] {"gamemode survival",
                "item replace entity @s hotbar.0 with minecraft:iron_sword",
                "item replace entity @s hotbar.1 with minecraft:oak_planks 16",
                "item replace entity @s hotbar.2 with minecraft:bow",
                "item replace entity @s hotbar.3 with minecraft:arrow 8",
                "xp set @s 3 levels", "item replace entity @s armor.chest with minecraft:air"}) {
                game.player.connection.sendCommand(line);
            }
            game.player.getInventory().setSelectedSlot(0);
        }),
        new Step("select", 160, game -> game.player.getInventory().setSelectedSlot(1)),
        new Step("rewind", 650, game -> game.player.getInventory().setSelectedSlot(0)),
        new Step("attack", 500, game -> KeyMapping.click(game.options.keyAttack.getKey())),
        new Step("", 600, game -> game.player.getInventory().setSelectedSlot(2)),
        new Step("use", 550, game -> {
            game.options.keyUse.setDown(true);
            KeyMapping.click(game.options.keyUse.getKey());
        }),
        new Step("release", 550, game -> game.options.keyUse.setDown(false)),
        command("xp", 550, "xp set @s 19 levels"),
        command("armor-up", 550, "item replace entity @s armor.chest with minecraft:diamond_chestplate"),
        command("armor-down", 550, "item replace entity @s armor.chest with minecraft:air"),
        new Step("", 600, game -> game.player.getInventory().setSelectedSlot(0)),
        command("lack", 600, "item replace entity @s hotbar.0 with minecraft:air"),
    };

    private final Step[] overlays = {
        new Step("", 1000, ReferenceCapture::skyView),
        new Step("chat-open", 600, game -> game.setScreenAndShow(new ChatScreen("", false))),
        new Step("chat-close", 650, ReferenceCapture::escape),
        command("chat-message", 700, "say GUI Tween reference message"),
        new Step("boss-open", 800, game -> {
            game.player.connection.sendCommand("bossbar add guitween:reference Reference");
            game.player.connection.sendCommand("bossbar set guitween:reference value 100");
            game.player.connection.sendCommand("bossbar set guitween:reference players @s");
        }),
        command("boss-hurt", 800, "bossbar set guitween:reference value 20"),
        command("boss-close", 800, "bossbar remove guitween:reference"),
        new Step("", 250, game -> {}),
    };

    private static void input(Minecraft game, int slot, int button, ContainerInput kind) {
        var menu = game.player.containerMenu;
        game.gameMode.handleContainerInput(menu.containerId, slot, button, kind, game.player);
    }

    private static void input(Minecraft game, int slot, ContainerInput kind) {
        input(game, slot, 0, kind);
    }

    // Inventory menu slots: 9-35 main, 36-44 hotbar, 0 crafting output, 1-4 crafting grid.
    // Hotbar 1 and 3 hold planks so the carried stack has twins.
    private final Step[] motion = {
        new Step("", 1500, game -> {
            for (String line : new String[] {"gamemode survival", "clear @s",
                "item replace entity @s hotbar.1 with minecraft:oak_planks 20",
                "item replace entity @s hotbar.2 with minecraft:stick 5",
                "item replace entity @s hotbar.3 with minecraft:oak_planks 10"}) {
                game.player.connection.sendCommand(line);
            }
        }),
        new Step("", 900, game -> game.setScreenAndShow(new InventoryScreen(game.player))),
        new Step("move", 600, game -> input(game, 38, ContainerInput.QUICK_MOVE)),
        new Step("swap", 600, game -> input(game, 9, 4, ContainerInput.SWAP)),
        new Step("same", 1300, game -> input(game, 37, ContainerInput.PICKUP)),
        new Step("place", 450, game -> input(game, 20, ContainerInput.PICKUP)),
        new Step("", 300, game -> input(game, 20, ContainerInput.PICKUP)),
        new Step("quick", 450, game -> {
            input(game, -999, 0, ContainerInput.QUICK_CRAFT);
            input(game, 18, 1, ContainerInput.QUICK_CRAFT);
            input(game, 19, 1, ContainerInput.QUICK_CRAFT);
            input(game, 20, 1, ContainerInput.QUICK_CRAFT);
            input(game, -999, 2, ContainerInput.QUICK_CRAFT);
        }),
        new Step("", 200, game -> {
            if (game.player.containerMenu.getCarried().isEmpty()) {
                input(game, 18, ContainerInput.PICKUP);
            }
        }),
        new Step("output", 450, game -> input(game, 1, 1, ContainerInput.PICKUP)),
        new Step("", 250, game -> {}),
    };

    // The game's own Escape code goes through Screen.keyPressed -> onClose, which is where GUI Tween starts its close animation.
    private static void escape(Minecraft game) {
        if (game.gui.screen() != null) game.gui.screen().keyPressed(new KeyEvent(com.mojang.blaze3d.platform.InputConstants.KEY_ESCAPE, 0, 0));
    }

    // Window open/close timing; "interrupt" closes 150 ms into an opening.
    private final Step[] window = {
        new Step("", 1500, game -> {
            for (String line : new String[] {"gamemode survival", "clear @s",
                "item replace entity @s hotbar.0 with minecraft:oak_planks 20",
                "item replace entity @s hotbar.1 with minecraft:chest 2"}) {
                game.player.connection.sendCommand(line);
            }
        }),
        new Step("", 800, game -> {}),
        new Step("open", 800, game -> game.setScreenAndShow(new InventoryScreen(game.player))),
        new Step("close", 800, ReferenceCapture::escape),
        new Step("reopen", 150, game -> game.setScreenAndShow(new InventoryScreen(game.player))),
        new Step("interrupt", 800, ReferenceCapture::escape),
    };

    private static final boolean SHOTS = !Boolean.getBoolean("guitween.noshots");
    private java.io.PrintWriter ticks;
    private java.lang.reflect.Field openTick, closeTick;

    // Per-frame trace of GUI Tween's own window counters (GUITweenUtility.openScreenTick / closeScreenTick).
    private void trace(String name, long elapsed) {
        try {
            if (ticks == null) {
                Files.createDirectories(OUTPUT);
                ticks = new java.io.PrintWriter(Files.newBufferedWriter(OUTPUT.resolve("ticks.csv")), true);
                ticks.println("phase,ms,open_tick,close_tick");
                Class<?> u = Class.forName("com.remarxk.guitween.GUITweenUtility");
                openTick = u.getField("openScreenTick");
                closeTick = u.getField("closeScreenTick");
            }
            ticks.println(name + "," + elapsed + "," + openTick.getFloat(null) + "," + closeTick.getFloat(null));
        } catch (Exception error) {
            throw new IllegalStateException("Could not trace GUI Tween counters", error);
        }
    }

    private void runSequence(Minecraft game, long now) {
        if (game.player == null) return;
        Step[] steps = switch (SCENARIO) {
            case "hud" -> hud; case "motion" -> motion; case "window" -> window; default -> overlays;
        };
        if (started == 0) {
            started = now;
            steps[0].action().accept(game);
            return;
        }
        if (phase >= steps.length) return;
        Step step = steps[phase];
        long elapsed = (now - started) / 1_000_000L;
        if (!step.name().isEmpty()) {
            if (SCENARIO.equals("window")) trace(step.name(), elapsed);
            if (SHOTS) capture(game, step.name(), elapsed);
        }
        if (elapsed < step.duration()) return;
        begin(now);
        if (phase < steps.length) steps[phase].action().accept(game);
        else game.stop();
    }

    private void begin(long now) {
        phase++;
        started = now;
        frame = 0;
        nextCapture = 0;
    }

    private void capture(Minecraft game, String name, long elapsed) {
        if (elapsed < nextCapture) return;
        nextCapture = elapsed + 12;
        Path file = OUTPUT.resolve("%s-%02d-%04d.png".formatted(name, frame++, elapsed));
        // Only the read-back stays on the render thread; PNG encoding would otherwise stall frames and slow
        // GUI Tween's per-frame clock (getGameTimeDeltaTicks) during the captured animation.
        Screenshot.takeScreenshot(game.gameRenderer.mainRenderTarget(), image -> WRITER.execute(() -> {
            try (image) {
                Files.createDirectories(OUTPUT);
                image.writeToFile(file);
            } catch (Exception error) {
                System.err.println("Could not save Java reference frame " + file + ": " + error);
            }
        }));
    }

    private static final java.util.concurrent.ExecutorService WRITER =
        java.util.concurrent.Executors.newFixedThreadPool(2, task -> {
            Thread thread = new Thread(task, "reference-png");
            thread.setDaemon(true);
            return thread;
        });

    private static void point(Minecraft game, int x, int y) {
        var window = game.getWindow();
        int scale = window.getGuiScale();
        game.mouseHandler.onMove(window.handle(), x * scale, y * scale, 0, 0);
    }

    private void button(Minecraft game, boolean down) {
        // Minecraft 26.3 receives SDL's left mouse button (1).
        game.mouseHandler.onButton(game.getWindow().handle(), new MouseButtonInfo(1, 0), down ? 1 : 0);
        pressed = down;
    }
}
