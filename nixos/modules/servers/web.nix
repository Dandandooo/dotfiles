{ config, pkgs, lib, nix-minecraft, ... }:

# Servers built from published modpacks (Modrinth, CurseForge, ...).
# Each source has a fetcher below. Each server is one `mkPackServer` call.
#
# Adding a pack:
#   1. Use the fetcher with `hash = lib.fakeHash;`.
#   2. Rebuild. The hash-mismatch error prints the real hash; paste it in.
#   3. Choose the server package to match the pack's loader version.
let
  # --- Fetchers -------------------------------------------------------------

  # Modrinth: the .mrpack *file* link (copy the Download button on a version page), e.g.
  #   https://cdn.modrinth.com/data/<project>/versions/<version>/Pack.mrpack
  # `pack.manifest.dependencies` holds the minecraft / fabric-loader / neoforge versions.
  modrinth = { url, hash }: pkgs.fetchModrinthModpack {
    inherit url;
    packHash = hash;
    side = "server";
  };

  # CurseForge: the pack's *server pack* zip (Files -> a version -> Additional Files).
  # Its file ID is the number at the end of the file page URL. Without an API key,
  # this endpoint lists the server packs for a pack version:
  #   https://www.curseforge.com/api/v1/mods/<projectId>/files/<fileId>/additional-files
  curseforge = { fileId, name, hash }:
    let id = toString fileId; in
    pkgs.fetchzip {
      # forgecdn splits the ID into 4 digits / the rest (with leading zeros removed).
      url = "https://mediafilez.forgecdn.net/files/${lib.substring 0 4 id}/"
        + "${toString (lib.toIntBase10 (lib.substring 4 (-1) id))}/${lib.escapeURL name}";
      inherit hash;
      stripRoot = false;
    };

  # --- Server template ------------------------------------------------------

  # Aikar's G1GC flags
  gcOpts = "-XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:G1HeapWastePercent=5 -XX:G1MixedGCCountTarget=4 -XX:InitiatingHeapOccupancyPercent=15 -XX:G1MixedGCLiveThresholdPercent=90 -XX:G1RSetUpdatingPauseTimePercent=5 -XX:SurvivorRatio=32 -XX:+PerfDisableSharedMem -XX:MaxTenuringThreshold=1";

  basePort = 2600;

  mkPackServer =
    { pack
    , package
    , port
    , motd
    , memory ? "8G"
      # Symlinked read-only from the store. Each one is replaced wholesale on pack updates.
    , link ? [ "mods" ]
      # Copied fresh on every start so that mods can write to them.
    , copy ? [ "config" ]
    , autoStart ? false
    , serverProperties ? { }
    }: {
      enable = true;
      inherit package autoStart;
      whitelist = import ./whitelist.nix;
      jvmOpts = "-Xmx${memory} -Xms${memory} ${gcOpts}";
      symlinks = lib.genAttrs link (dir: "${pack}/${dir}");
      files = lib.foldl' (acc: dir: acc // nix-minecraft.lib.collectFilesAt pack dir) { } copy;
      serverProperties = {
        server-port = port;
        inherit motd;

        white-list = true;
        enforce-whitelist = true;
        online-mode = true;
        enforce-secure-profile = true;
        enable-rcon = false;

        # Modded flight (jetpacks etc.) gets kicked otherwise.
        allow-flight = true;
        spawn-protection = 0;
      } // serverProperties;
    };
in
{
  services.minecraft-servers.servers = {
    # All the Mons: ATM10 plus Cobblemon, on NeoForge 1.21.1.
    # https://www.curseforge.com/minecraft/modpacks/all-the-mons
    # Manual start: sudo systemctl start minecraft-server-atmons
    atmons = mkPackServer {
      pack = curseforge {
        fileId = 9900591; # ServerFiles-2.2.1.zip, the server pack for All-the-Mons-2.2.1
        name = "ServerFiles-2.2.1.zip";
        hash = "sha256-S8P8YHVxjtS+HtMwnJNJa0HZLgwrQ0VwJzKWomZHTdo=";
      };
      # Must match NEOFORGE_VERSION in the pack's startserver.sh.
      package = pkgs.neoforgeServers.neoforge-1_21_1-21_1_268;
      port = basePort + 1;
      motd = "§o§7All the Mons§r";
      memory = "10G";
      # global_packs force-loads ./datapacks. kubejs scripts may write to their own directory.
      link = [ "mods" "datapacks" ];
      copy = [ "config" "kubejs" ];
      serverProperties = {
        difficulty = "normal";
        # Taken from the pack's startserver.sh: heavy worldgen trips the watchdog otherwise.
        max-tick-time = 180000;
        view-distance = 10;
        simulation-distance = 6;
      };
    };

    # Homestead: cozy farming/building pack, Fabric 1.20.1.
    # https://modrinth.com/modpack/homestead
    # Manual start: sudo systemctl start minecraft-server-homestead
    homestead = let
      pack = modrinth {
        url = "https://cdn.modrinth.com/data/6HvKwSky/versions/6C8Kc0Ea/Homestead%202.0.2.mrpack";
        hash = "sha256-5ANJBRJZuinI2CDG03Q//7LMsSVC4gIKbgThQIlM1ng=";
      };
      deps = pack.manifest.dependencies;
    in mkPackServer {
      inherit pack;
      # Loader and Minecraft versions follow the pack's manifest automatically.
      package = pkgs.fabricServers."fabric-${lib.replaceStrings [ "." ] [ "_" ] deps.minecraft}".override {
        loaderVersion = deps.fabric-loader;
      };
      port = basePort + 2;
      motd = "§o§7Homestead§r";
      # scripts = CraftTweaker, patchouli_books = guide books, datapacks = pack compat datapacks.
      link = [ "mods" "datapacks" "scripts" "patchouli_books" ];
      copy = [ "config" "kubejs" ];
      serverProperties = {
        difficulty = "normal";
        view-distance = 12;
        simulation-distance = 8;
      };
    };

    # Landscapes Reimagined Genesis: Terralith worldgen, YUNG's/MES/MVS structures, Create + addons, questline. Fabric 1.20.1.
    # https://modrinth.com/modpack/landscapes-reimagined-genesis
    # Manual start: sudo systemctl start minecraft-server-genesis
    genesis = let
      pack = modrinth {
        url = "https://cdn.modrinth.com/data/MdznSbKA/versions/sNVLpajC/Landscapes%20Reimagined%20-%20Genesis%20v3.3.0.mrpack";
        hash = "sha256-AITwMf4vtdrXiPoWQSKLSOKxQW6kgtoppttt8D/3J3k=";
      };
      deps = pack.manifest.dependencies;
    in mkPackServer {
      inherit pack;
      package = pkgs.fabricServers."fabric-${lib.replaceStrings [ "." ] [ "_" ] deps.minecraft}".override {
        loaderVersion = deps.fabric-loader;
      };
      port = basePort + 3;
      motd = "§o§7Landscapes Reimagined: Genesis§r";
      # patchouli_books = guide books. kubejs scripts may write to their own directory.
      link = [ "mods" "patchouli_books" ];
      copy = [ "config" "kubejs" ];
      serverProperties = {
        difficulty = "normal";
        view-distance = 12;
        simulation-distance = 8;
      };
    };
  };
}
