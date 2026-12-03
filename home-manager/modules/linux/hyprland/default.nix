{ inputs, pkgs, lib, config, ... }: let

    hypr-plugins = inputs.hyprland-plugins.packages.${pkgs.system};

in {
    imports = [
        ./keybinds.nix
        ./monitors.nix # outputs, scaling and workspace placement (runtime, hotplug-aware)
        # ./cursor.nix # managed by stylix now
    ];

    wayland.windowManager.hyprland = {
        enable = true;
        configType = "lua";
        systemd = {
            enable = false;
            extraCommands = lib.mkBefore [
                "systemctl --user stop graphical-session.target"
                "systemctl --user start hyprland-session.target"
            ];
        };
        plugins = [
            # hypr-plugins.hy3
            # hypr-plugins.hyprtrails
            # hypr-plugins.borders-plus-plus
        ];

        extraConfig = ''
            -- "Smart gaps": a lone tiled (or fullscreen) window fills the
            -- workspace with no gaps, border or rounding.
            hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
            hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
            hl.window_rule({
                name  = "no-gaps-wtv1",
                match = { float = false, workspace = "w[tv1]" },
                border_size = 0,
                rounding    = 0,
            })
            hl.window_rule({
                name  = "no-gaps-f1",
                match = { float = false, workspace = "f[1]" },
                border_size = 0,
                rounding    = 0,
            })

            hl.on("hyprland.start", function()
                -- bar, launcher, notifications, wallpaper, lock + idle (see ../noctalia)
                hl.exec_cmd("noctalia")
            end)

            hl.env("GDK_BACKEND", "wayland")

            hl.config({
                general = {
                    gaps_in = 5,
                    gaps_out = 10,
                    border_size = 3,

                    col = {
                        active_border = { colors = { "rgba(f9cc6cee)", "rgba(fd6883ee)" }, angle = 45 },
                        inactive_border = "rgba(595959aa)",
                    },

                    layout = "master",

                    allow_tearing = false,
                },

                decoration = {
                    rounding = 17,

                    blur = {
                        enabled = true,
                        size = 3,
                        passes = 2,
                    },
                },

                input = {
                    kb_layout = "us",

                    follow_mouse = 1,
                    mouse_refocus = false,

                    accel_profile = "flat",
                    force_no_accel = true,
                    touchpad = { natural_scroll = true },

                    sensitivity = 0,
                },

                animations = { enabled = true },

                dwindle = { preserve_split = true },

                misc = {
                    force_default_wallpaper = -1,
                    vrr = 2, -- 2 = adaptive sync only in fullscreen apps (1 = always, causes desktop refresh swings)
                },

                xwayland = { force_zero_scaling = true },
            })

            hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

            hl.animation({ leaf = "windows",          enabled = true, speed = 5,  bezier = "myBezier" })
            hl.animation({ leaf = "windowsOut",       enabled = true, speed = 7,  bezier = "default", style = "popin 80%" })
            hl.animation({ leaf = "border",           enabled = true, speed = 10, bezier = "default" })
            hl.animation({ leaf = "borderangle",      enabled = true, speed = 8,  bezier = "default" })
            hl.animation({ leaf = "fade",             enabled = true, speed = 7,  bezier = "default" })
            hl.animation({ leaf = "workspaces",       enabled = true, speed = 6,  bezier = "default" })
            hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4,  bezier = "default", style = "slidefadevert -100%" })

            -- Noctalia's recommended Hyprland rules (docs.noctalia.dev, Compositor Settings → Hyprland):
            -- it animates its own surfaces (Hyprland's layer animations on top glitch),
            -- blur behind them, and float the settings window.
            local noctalia_layers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
            hl.layer_rule({ name = "noctalia-no-anim", match = { namespace = noctalia_layers }, no_anim = true })
            hl.layer_rule({
                name = "noctalia-blur",
                match = { namespace = noctalia_layers },
                ignore_alpha = 0.5,
                blur = true,
                blur_popups = true,
            })
            hl.window_rule({
                match = { class = "dev.noctalia.Noctalia" },
                float = true,
                size = "monitor_w*0.5625 monitor_h*0.85",
            })
            hl.window_rule({ match = { class = "steap_app_291550" }, fullscreen = true })
            hl.window_rule({
                match = { class = "firefox", title = "^Picture-in-Picture$" },
                move = "(monitor_w-window_w-10) (monitor_h-window_h-10)",
                opacity = "0.5 1.0",
                persistent_size = true,
                no_initial_focus = true,
                content = "video",
                no_blur = true,
                float = true,
                pin = true,
            })
        '';
    };
}
