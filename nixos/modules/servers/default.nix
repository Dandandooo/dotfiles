{ config, pkgs, lib, nix-minecraft, ... }:

{
  imports = [
    nix-minecraft.nixosModules.minecraft-servers
    ./custom.nix
    ./vanilla.nix
    ./web.nix
  ];

  nixpkgs.overlays = [
    nix-minecraft.overlay
  ];

  services.minecraft-servers = {
    enable = true;
    eula = true;
    openFirewall = true;
    dataDir = "/minecraft/servers";
    managementSystem = {
      systemd-socket = {
        enable = false;
      };
      tmux = {
        enable = true;
        # /run/minecraft is created by systemd (RuntimeDirectory) for each server unit.
        # Attach with: sudo -u lunchbox tmux -S /run/minecraft/<name>.sock attach
        socketPath = name: "/run/minecraft/${name}.sock";
      };
    };
    user = "lunchbox";
    group = "minecraft";
  };

  # Service account only: no password, no login shell, no home.
  users.users.lunchbox = {
    isSystemUser = true;
    group = "minecraft";
    description = "Minecraft Server";
  };
  users.groups.minecraft = { };

  # Egress lockdown: the servers are internet-facing and run lots of third-party
  # mod code, so if one is ever compromised it must not be able to reach the
  # home LAN (router admin, other devices) or the tailnet. Only NEW outbound
  # connections from the server user are filtered: replies to players (LAN,
  # tailnet or internet) are ESTABLISHED and unaffected, and public internet
  # (Mojang auth, mod APIs) stays open. DNS goes through Tailscale's MagicDNS,
  # so that one address is allowed on port 53.
  networking.firewall = let
    user = config.services.minecraft-servers.user;
    chain = "nixos-mc-egress";
    cleanup = ''
      ip46tables -D OUTPUT -m owner --uid-owner ${user} -m conntrack --ctstate NEW -j ${chain} 2>/dev/null || true
      ip46tables -F ${chain} 2>/dev/null || true
      ip46tables -X ${chain} 2>/dev/null || true
      ip46tables -F ${chain}-reject 2>/dev/null || true
      ip46tables -X ${chain}-reject 2>/dev/null || true
    '';
  in {
    extraCommands = cleanup + ''
      ip46tables -N ${chain}-reject
      ip46tables -A ${chain}-reject -m limit --limit 6/min -j LOG --log-prefix "mc-egress-blocked: "
      ip46tables -A ${chain}-reject -j REJECT

      ip46tables -N ${chain}
      # MagicDNS
      iptables -w -A ${chain} -d 100.100.100.100 -p udp --dport 53 -j RETURN
      iptables -w -A ${chain} -d 100.100.100.100 -p tcp --dport 53 -j RETURN
      ip6tables -w -A ${chain} -d fd7a:115c:a1e0::53 -p udp --dport 53 -j RETURN
      ip6tables -w -A ${chain} -d fd7a:115c:a1e0::53 -p tcp --dport 53 -j RETURN
      # Private / LAN / tailnet / link-local ranges (includes this host's own IPs)
      for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 100.64.0.0/10 169.254.0.0/16 224.0.0.0/4; do
        iptables -w -A ${chain} -d "$net" -j ${chain}-reject
      done
      for net in fc00::/7 fe80::/10 ff00::/8; do
        ip6tables -w -A ${chain} -d "$net" -j ${chain}-reject
      done

      ip46tables -A OUTPUT -m owner --uid-owner ${user} -m conntrack --ctstate NEW -j ${chain}
    '';
    extraStopCommands = cleanup;
  };

  # Extra sandboxing on top of nix-minecraft's defaults: the whole filesystem is
  # read-only to the server except its own data dir (and /run/minecraft).
  systemd.services = lib.mapAttrs' (name: _: lib.nameValuePair "minecraft-server-${name}" {
    serviceConfig = {
      ProtectSystem = "strict";
      ReadWritePaths = [ "${config.services.minecraft-servers.dataDir}/${name}" ];
      NoNewPrivileges = true;
    };
  }) (lib.filterAttrs (_: s: s.enable) config.services.minecraft-servers.servers);
}
