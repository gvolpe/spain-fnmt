# Spain's Configurador FNMT for Nix

[![Nix-build](https://github.com/gvolpe/spain-fnmt/actions/workflows/ci.yml/badge.svg)](https://github.com/gvolpe/spain-fnmt/actions/workflows/ci.yml)

Nixifies the `configuradorfnmt-5.1.3_amd64.deb` file from the [FNMT configuration page](https://www.sede.fnmt.gob.es/certificados/persona-fisica/obtener-certificado-software/configuracion-previa). The DEB is fetched automatically using `fetchurl`, with its version and SHA-256 pinned in `package.nix`.

It uses `buildFHSEnv` (Bubblewrap) because the signed Java application searches standard Linux paths for NSS certificate libraries. It preserves the bundled Temurin Java 21 runtime and supplies the NixOS libraries needed by Java, the GUI, NSS and PC/SC. It does not execute Debian maintainer scripts.

## Certificates

On Firefox, go to [Settings -> Privacy and Security](about:preferences#connectionSecurity) -> `Certificates` -> `Manage certificates` -> `Your Certificates` -> `Import...` and select the `cert.p12` file you've got from the Spanish government. This can later be used to authorize access to different sites via the "DNIe / Certificado" option.

**NOTE**: only tested on Firefox v161.0, but it may work on different browsers.

## Install

Add this to your flake's inputs:

```nix
{
  inputs.url.spain-fnmt = "github:gvolpe/spain-fnmt";
}
```

In Home Manager, install the default package so the desktop entry is discoverable, and register the scheme handler.

```nix
{
  home.packages = [ spain-fnmt.packages.${system}.default ];
  xdg.mimeApps.defaultApplications."x-scheme-handler/fnmtcr" = "configuradorfnmt.desktop";
}
```

And you're all set! Whenever a certificate is required to be authorized on the browser, the `fnmt` program will handle it.

### Run

If you run the program manually, you'll just get a UI dialog that when dismissed, terminates the program.

<details>
<summary>Expand to see the expected logs</summary>

```console
$ configuradorfnmt
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Aplicacion FNMT de solicitud de certificados version 5.1.3
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Directorio de ejecucion: /nix/store/rj164bci26nm7msh32r7gg5y5ylsbdaq-configuradorfnmt-unwrapped-5.1.3/lib/configuradorfnmt/configuradorfnmt.jar
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Sistema operativo: Linux
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Version del sistema operativo: 7.3.7
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Arquitectura del sistema operativo: amd64
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Version de Java: 21.0.13
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Fabricante de la JVM: Eclipse Adoptium
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Idioma por defecto: en_US
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.CertRequest printSystemInfo
INFO: Informacion especifica de Linux:
Static hostname: aorus
       Icon name: computer-desktop
         Chassis: desktop 🖥️
      Machine ID: ...
         Boot ID: ...
Operating System: NixOS 27.05 (Axolotl)
     CPE OS Name: cpe:/o:nixos:nixos:27.05
          Kernel: Linux 7.3.7
    Architecture: x86-64
 Hardware Vendor: Gigabyte Technology Co., Ltd.
  Hardware Model: ...
Hardware Version: -CF-WCP
Firmware Version: F7
   Firmware Date: Tue 2024-09-03
    Firmware Age: 2y 3month 2w
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.ProxyUtil setDefaultProxy
INFO: No se usara proxy para las conexiones de red
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.ui.LookAndFeelManager applyLookAndFeel
INFO: Establecido el 'Look and Feel' de la aplicacion
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.DerbyPrivateKeyDaoV3 open
INFO: Se inicia la conexion con la BBDD
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.DerbyPrivateKeyDaoV3 open
INFO: Preparando las consultas SQL
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.DerbyPrivateKeyDaoV3 open
INFO: BBDD abierta (V2): org.apache.derby.impl.jdbc.EmbedConnection@938405008 (XID = 295), (SESSIONID = 1), (DATABASE = FnmtKeysV2), (DRDAID = null) 
Dec 18, 2026 8:18:22 AM es.gob.fnmt.cert.certrequest.Updater checkForUpdates
INFO: Se ha configurado en el sistema que se omita la busqueda de actualizaciones
Dec 18, 2026 8:18:27 AM es.gob.fnmt.cert.certrequest.DerbyPrivateKeyDaoV3 close
INFO: Cerrada BBDD: java.sql.SQLNonTransientConnectionException: Database 'FnmtKeysV2' shutdown.
Dec 18, 2026 8:18:27 AM es.gob.fnmt.cert.certrequest.CertRequest main
INFO: Cierre completo de la aplicacion (GUI)
```

</details>

### Update checks

The wrapper defaults `CERTREQUEST_AVOID_UPDATE_CHECK` to `true`, using the application's built-in option to skip automatic update checks. To install a newer application version, update `version` and the `fetchurl` hash in `package.nix`, then rebuild. No manually downloaded version file is needed; the updater only accepts HTTPS URLs.

To opt back into the vendor's check:

```sh
CERTREQUEST_AVOID_UPDATE_CHECK=false nix run .
```

With that check enabled, version 5.1.3 may log `SSLHandshakeException` with an unsupported issuer named `AC SERVIDORES SEGUROS TIPO2 G2R` when checking for updates on FNMT's website. The application installs a custom TLS trust manager that accepts only six embedded issuer certificates. Inspection of those certificates confirmed that this issuer is absent. Adding a system CA bundle or changing Java's default truststore does not change this application-specific check.

Skipping the update check leaves TLS certificate verification unchanged for other operations. Those operations still use the application's embedded trust manager, and certificate issuance has not been verified. Resolving the embedded issuer list requires an upstream application update or a separately reviewed application patch.
