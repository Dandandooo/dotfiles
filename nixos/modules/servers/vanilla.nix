{ config, pkgs, ... }:

{
    services.minecraft-servers.servers = let 
        _serverProperties = {
            difficulty = 2;

            white-list = true;
            enforce-whitelist = true;
            online-mode = true;
            enforce-secure-profile = true;

            motd = "ts is vanilla bro";

            view-distance = 18;
            simulation-distance = 10;

            spawn-protection = 0;

            # Stop ticking the world after 5 min with nobody online.
            pause-when-empty-seconds = 300;
        };
        _whitelist = import ./whitelist.nix;
        _jvmOpts = "-Xmx8G -Xms4G ${_gcOpts}";
        # Aikar's G1GC flags (the <12G variant)
        _gcOpts = "-XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:G1HeapWastePercent=5 -XX:G1MixedGCCountTarget=4 -XX:InitiatingHeapOccupancyPercent=15 -XX:G1MixedGCLiveThresholdPercent=90 -XX:G1RSetUpdatingPauseTimePercent=5 -XX:SurvivorRatio=32 -XX:+PerfDisableSharedMem -XX:MaxTenuringThreshold=1";
        # Copied in fresh on every start (nix-minecraft `files`); Paper fills in
        # all other keys with defaults. No _version -> Paper assumes latest.
        _paperFiles = {
            "config/paper-world-defaults.yml".value = {
                # Faster redstone; update order differs slightly from vanilla.
                misc.redstone-implementation = "ALTERNATE_CURRENT";
                environment.optimize-explosions = true;
            };
        };
        basePort = 2500;
    in {
        paper-21_11 = {
            enable = true;
            autoStart = false;
            package = pkgs.paperServers.paper-1_21_11;
            whitelist = _whitelist;
            serverProperties = {
                server-port = basePort + 1;
            } // _serverProperties;
            jvmOpts = _jvmOpts;
            files = _paperFiles;
        };

        paper-21_1 = {
            enable = true;
            autoStart = false;
            package = pkgs.paperServers.paper-1_21_1;
            whitelist = _whitelist;
            serverProperties = {
                server-port = basePort + 2;
            } // _serverProperties;
            jvmOpts = _jvmOpts;
            files = _paperFiles;
        };

        paper-26_3 = {
            enable = true;
            autoStart = true;
            package = pkgs.paperServers.paper-26_3;
            whitelist = _whitelist;
            serverProperties = {
                server-port = basePort + 3;
            } // _serverProperties;
            # 2 players at view-distance 18. Xms = Xmx per Aikar (AlwaysPreTouch commits it up front).
            jvmOpts = "-Xmx4G -Xms4G ${_gcOpts}";
            files = _paperFiles;
            # Symlink individual jars (not the whole plugins/ dir) so plugins
            # can still create their own config/data folders next to them.
            symlinks = {
                # Chunk pre-generation
                "plugins/Chunky.jar" = pkgs.fetchurl {
                    url = "https://cdn.modrinth.com/data/fALzjamp/versions/RBuKjN4k/Chunky-Paper-1.5.66.jar";
                    sha512 = "c67b14569b8624d8d4ca550f0a064703e144d388073b4c34a913c3bd34ea39351bef504542101d7f85b499b4de95c24d027a62ee64aad3f9a7051ae4bec80c52";
                };
            };
        };

        # Separate world for speedruns. Manual start only:
        #   sudo systemctl start minecraft-server-speedrun
        speedrun = {
            enable = true;
            autoStart = false;
            package = pkgs.paperServers.paper-26_3;
            whitelist = _whitelist;
            # Override comes last so it wins over the shared difficulty.
            serverProperties = _serverProperties // {
                server-port = basePort;
                difficulty = 3; # hard
            };
            jvmOpts = "-Xmx4G -Xms4G ${_gcOpts}";
            files = _paperFiles;
            symlinks = {
                "plugins/Chunky.jar" = pkgs.fetchurl {
                    url = "https://cdn.modrinth.com/data/fALzjamp/versions/RBuKjN4k/Chunky-Paper-1.5.66.jar";
                    sha512 = "c67b14569b8624d8d4ca550f0a064703e144d388073b4c34a913c3bd34ea39351bef504542101d7f85b499b4de95c24d027a62ee64aad3f9a7051ae4bec80c52";
                };
            };
        };
    };

}
