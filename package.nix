{ lib
, stdenvNoCC
, dpkg
, buildFHSEnv
, makeDesktopItem
, writeShellScript
, fetchurl
}:

let
  version = "5.1.3";

  # Extract only this archive; never use the working directory as a source.
  # In particular, certificate/private-key files must stay out of the store.
  payload = stdenvNoCC.mkDerivation {
    pname = "configuradorfnmt-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://descargas.cert.fnmt.es/Linux/configuradorfnmt-${version}_amd64.deb";
      hash = "sha256-oM6VqxR1DJqS0q//JAuuXcSbgAaW+sMzraAOeL+XK4Q=";
    };

    nativeBuildInputs = [ dpkg ];
    unpackPhase = ''
      runHook preUnpack
      dpkg-deb --extract "$src" .
      runHook postUnpack
    '';
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib"
      cp -r usr/lib/configuradorfnmt "$out/lib/"
      runHook postInstall
    '';

    # Keep the vendor runtime intact; its ELF interpreter works inside the FHS env.
    dontFixup = true;
    meta = {
      license = lib.licenses.unfree;
      platforms = [ "x86_64-linux" ];
    };
  };

  desktopItem = makeDesktopItem {
    name = "configuradorfnmt";
    desktopName = "Configurador FNMT";
    comment = "Solicitud e instalación de certificados FNMT-RCM";
    exec = "configuradorfnmt %u";
    icon = "configuradorfnmt";
    terminal = false;
    categories = [ "Office" ];
    mimeTypes = [ "x-scheme-handler/fnmtcr" ];
    startupWMClass = "configuradorfnmt";
    extraConfig = {
      "X-KDE-Protocols" = "fnmtcr";
    };
  };
in
buildFHSEnv {
  pname = "configuradorfnmt";
  inherit version;

  # NSS lookup is hardcoded to FHS paths inside the signed application JAR.
  targetPkgs = pkgs: with pkgs; [
    alsa-lib
    fontconfig
    freetype
    gtk3
    nss
    pcsclite
    xdg-utils
    libx11
    libxext
    libxi
    libxrender
    libxtst
  ] ++ [ payload ];

  multiArch = false;

  # Quote "$@" so the browser's URL remains one argument, including any '&'.
  runScript = writeShellScript "configuradorfnmt-start" ''
    # Update the packaged application through Nix; the vendor check uses stale CA pins.
    export CERTREQUEST_AVOID_UPDATE_CHECK="''${CERTREQUEST_AVOID_UPDATE_CHECK:-true}"
    cd /usr/lib/configuradorfnmt
    exec ./jre/bin/java \
      -classpath configuradorfnmt.jar:bcpkix-fips.jar:bc-fips.jar:bcutil-fips.jar \
      es.gob.fnmt.cert.certrequest.CertRequest "$@"
  '';
  extraInstallCommands = ''
    mkdir -p "$out/share/applications" "$out/share/icons/hicolor/64x64/apps"
    cp ${desktopItem}/share/applications/* "$out/share/applications/"
    cp ${payload}/lib/configuradorfnmt/configuradorfnmt.png \
      "$out/share/icons/hicolor/64x64/apps/configuradorfnmt.png"
  '';

  meta = {
    description = "FNMT-RCM certificate request and installation utility";
    homepage = "https://www.sede.fnmt.gob.es/certificados/persona-fisica/obtener-certificado-software/configuracion-previa";
    license = lib.licenses.unfree;
    maintainers = [ lib.maintainers.gvolpe ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "configuradorfnmt";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
