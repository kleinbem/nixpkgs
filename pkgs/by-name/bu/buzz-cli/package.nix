{
  cacert,
  fetchFromGitHub,
  lib,
  rustPlatform,
  stdenv,
}:

rustPlatform.buildRustPackage {
  pname = "buzz-cli";
  # The CLI crates have no releases of their own: build the workspace at Buzz
  # Desktop releases, which ship these binaries.
  version = "0.1.0-unstable-2026-12-16";
  __structuredAttrs = true;
  __darwinAllowLocalNetworking = true;

  src = fetchFromGitHub {
    owner = "block";
    repo = "buzz";
    rev = "3619c25a94f75dd18c1479b45664b2023a1ebca4";
    hash = "sha256-xHpPqNNvf+5ltz9pkTU4AO5XZ9raHnYO1/Trf46kp9Q=";
  };

  cargoHash = "sha256-BIX1o44/Evyejnu40ao2KUEG1CfA6/XoSI3imHuTc34=";
  cargoBuildFlags = [ "--package=buzz-cli" ];
  cargoTestFlags = [ "--package=buzz-cli" ];

  # reqwest initializes its rustls client in tests and needs a CA bundle.
  nativeCheckInputs = [ cacert ];

  checkFlags = lib.optionals stdenv.hostPlatform.isLinux [
    # Runs the CLI with a cleared environment, so without SSL_CERT_FILE, and the
    # sandbox has no /etc/ssl: the client finds no CA roots ("builder error").
    # no-link: sandbox-only, the binary works with the system's CA roots.
    "--skip=a_rebind_reports_the_move_once_and_warns_on_a_stale_announcement"
  ];

  env = lib.optionalAttrs (stdenv.hostPlatform.isDarwin && stdenv.hostPlatform.isAarch64) {
    # Avoid nondeterministic LC_UUIDs emitted by ld64 on arm64.
    RUSTFLAGS = "-C link-arg=-Wl,-no_uuid";
  };

  preBuild = ''
    # Remap transient Nix build paths for reproducible output.
    export RUSTFLAGS="--remap-path-prefix=$NIX_BUILD_TOP=/build ''${RUSTFLAGS:-}"
    export NIX_CFLAGS_COMPILE="-ffile-prefix-map=$NIX_BUILD_TOP=/build ''${NIX_CFLAGS_COMPILE:-}"
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Agent-first CLI for Buzz relay";
    homepage = "https://github.com/block/buzz";
    license = lib.licenses.asl20;
    mainProgram = "buzz";
    maintainers = with lib.maintainers; [
      sebfried
      kleinbem
    ];
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
}
