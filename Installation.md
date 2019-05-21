# Download and Installation Instructions

<div style='background:#fdc;border:2px solid #d00;color:#500;margin:1em 0;padding:.5em;width:70%'>
<strong>Warning:</strong> Several people have complained that when old files are deleted from the client, they are removed very quickly by housekeeping. This is a known limitation of the housekeeping algorithm. We are working on a solution. In the mean time we advise all users to have alternative backup arrangements for unchanging (archived) files, to protect them in case of deletion.
</div>

## Other Languages

 * [Instructions in German](http://www.pro-linux.de/berichte/boxbackup.html) by Hans-Joachim Baader

## Important Note

Please pay attention to the [Upgrading](#Upgrading) section below if you:

 * have previously run any version of Box Backup on any of your systems; or
 * plan to run different versions on different systems; or
 * copy configuration files from an older installation of Box Backup; or
 * configure Box Backup without using the `bbackupd-config` command.

Please pay special attention to the [Upgrading to 0.11](011) page if you want to run 0.11 on any of your systems.

## Binary Packages

The easiest way to install Box Backup is to download and install a binary package. These are available for the following operating systems:

 * [Debian](#Debian)
 * [FreeBSD](#FreeBSD)
 * [Microsoft Windows](#Windows)
 * [Gentoo Linux](#GentooLinux)
 * [Arch Linux (AUR)](#ArchLinux)
 * [RPM-based systems](#RPMPackages)

If you know of any pre-packaged and supported versions for other architectures then please update this part of the wiki.

If you have a different system to the above then you'll need to build it from the [source code](SourceCodeRepository) by following the [GeneralInstall](GeneralInstall) instructions.

## Source Code

If no binary package is available, or you need a more recent version to fix a bug, then you can download and compile the source code.

Please use the latest commit on the master branch on [GitHub](GitHub) unless you have a very good reason not to (for example, if you know for sure that it has an issue that was recently introduced and not yet fixed). 

We use continuous integration to test new commits before pushing them to the master branch. This should ensure that the master branch always passes all of our tests, and is of sufficient quality for a release. We do not plan to make any specific numbered version releases any more, since the master branch is always of release quality.

Problems in older releases will likely only be fixed by a new commit on the master branch, not by backporting to a maintenance branch. We hope to avoid maintenance branches completely.

## Packaged Versions

### Debian

Official packages are available for Box Backup in Debian main:

 * http://packages.debian.org/unstable/utils/boxbackup-client
 * http://packages.debian.org/unstable/utils/boxbackup-server

thus, if you are running debian unstable, you are ready to install.

Box Backup 0.11 (rc8 or later) packages built for lenny can be found here, maintained by Reinhard Tartler:

 * http://backports.debian.org/debian-backports/pool/main/b/boxbackup/

These commands will enable the debian-backports repository:

```
$ echo deb http://backports.debian.org/debian-backports lenny-backports-sloppy main >
/etc/apt/sources.list.d/debian-backports.list
$ apt-get update
```

Build status (with logs) is here:
https://buildd.debian.org/status/package.php?p=boxbackup&suite=lenny-backports-sloppy

if you are running debian etch, a backport of the official packages is available on backports.org - see http://backports.org/dokuwiki/doku.php?id=instructions for instructions on how to use packages from backports.org.

if you are running sarge (oldstable) on i386 the following unofficial repository from Jérôme Schell may still be of interest: (but upgrading to etch may be the better plan ;)

```
deb http://debian.myreseau.org/ sarge main
deb-src http://debian.myreseau.org/ sarge main
```

in either case use something like 

```
apt-get install boxbackup-client
```

to install.

### RPM Packages

Instructions on building your own Redhat packages (RPMs), also applicable to Fedora, SuSE and Mandriva, are available on the [CompileLinuxRPM](CompileLinuxRPM) page. If you know of any supported pre-built packages then please update this part of the wiki.

### Windows

To install the Windows client, please follow these steps:

 * Read the [known issues with the Windows client](https://github.com/boxbackup/boxbackup/issues?q=is%3Aissue+is%3Aopen+label%3Awindows)
 * Download the [latest pre-compiled client](WindowsClientReleases)
 * Follow the [Windows installation instructions](CompilationOnWindows#installation)

If you have a deep desire to build your own binaries from source, it is possible, but if it doesn't work then we may not be able to help you much. The source code can be downloaded and compiled by following the [Windows build instructions](CompilationOnWindows).

### FreeBSD

A [FreeBSD port](http://www.freshports.org/sysutils/boxbackup) is also available. This can be installed by either:

 * Running the binary package: `pkg_add -r boxbackup`
 * Compiling from ports: `cd /usr/ports/sysutils/boxbackup; make install clean`

Notes:

 * GNU Readline support has been disabled by default, but can be enabled by installing from ports.
 * If GNU Readline is not enabled, then bbackupquery has no line editing ability, due to FreeBSD's implementation of libedit not being detected by autoconf. Hopefully this will be fixed in a future release.

### Gentoo Linux

Box Backup is available within the standard Portage tree as _app-backup/boxbackup_, although version 0.10 is currently marked as unstable and so you'll have to unmask it to install it. Do that as follows:

```
echo ~app-backup/boxbackup-0.10 ~x86 >> /etc/portage/package.keywords
emerge -aDvt boxbackup
```

The ebuild will, by default, install both the client and server portions. If you're installing a machine that will only be a client then you can add the _client-only_ _USE_ flag for a slightly smaller install. There are also a couple of path differences to be aware of:

 * The configuration files live in _/etc/boxbackup_ rather than the _/etc/box_ directory often discussed in this documentation. The contents of this directory are the same, however.
 * The binaries and scripts are installed into _/usr/sbin_ rather than _/usr/local/bin_.

### Arch Linux

Box Backup is availabe as AUR package for the [BoxBackup Server](https://aur.archlinux.org/packages/bo/boxbackup-server/boxbackup-server.tar.gz) and [BoxBackup Client](https://aur.archlinux.org/packages/bo/boxbackup-client/boxbackup-client.tar.gz).

The package must be build before it can be installed (example for the server below). For further information, see the section [Installing packages](https://wiki.archlinux.org/index.php/AUR_User_Guidelines#Installing_packages) of the [AUR User Guidelines](https://wiki.archlinux.org/index.php/AUR_User_Guidelines)

```
mkdir -p /usr/src/aur
cd /usr/src/aur
wget https://aur.archlinux.org/packages/bo/boxbackup-server/boxbackup-server.tar.gz
tar -xf boxbackup-server.tar.gz
cd boxbackup-server
makepkg --asroot -s
```

After building the package you can install it with the following steps (package names may differ):

```
pacman -U boxbackup-server-0.11.1-0-x86_64.pkg.tar.xz
```

After that, follow the instructions to [configure the server](ConfiguringAServer).
The same steps work for the client, followed by the instructions in [configure the client](ConfiguringAClient).

* The binaries and scripts are installed into `/usr/bin` rather than `/usr/local/bin`.
* The packae does not install default configuration files. These must be created manually.
* Currently, there are no systemd files included in the package. But you can use the following examples (Adopt the config paths to you installation):

```
# /etc/systemd/system/boxbackup.service
# This service file runs an Box Backup daemon that listens on the public IP.

[Unit]
Description=Box Backup Server
Wants=network.target
After=network.target

[Service]
ExecStart -F -c /etc/boxbackup/bbstored.conf
KillMode=process
Restart=always

[Install]
WantedBy=multi-user.target
```
```
# /etc/systemd/system/boxclient.service
# This service file runs an Box Backup daemon that runs backups on demand.

[Unit]
Description=Box Backup Client
Wants=network.target
After=network.target

[Service]
ExecStart=/usr/bin/bbackupd -F -c /etc/boxclient/bbackupd.conf
KillMode=process
Restart=always

[Install]
WantedBy=multi-user.target
```

## Compiling from Source

We recommend that you download one of the [official release tarballs](https://github.com/boxbackup/boxbackup/releases) unless you want to try out a development version or help us with testing and debugging.

If you have downloaded the source code [from the repository](SourceCodeRepository) instead of an official release tarball, then you won't have a `configure` file, and you must run the `bootstrap` script first:

```
./bootstrap
```

In either case, follow the instructions on the [general installation](GeneralInstall) page.

### Solaris and [OpenSolaris](OpenSolaris)

Please install [Blastwave](http://www.blastwave.org/howto.html) and then use it to install the following packages:

 * `autoconf` and `automake` if building from the repository (not needed if building from a release tarball)
 * `berkeleydb44` (optional but recommended)
 * `openssl` and `openssl_devel`
 * `zlib`
 * `readline` (optional but recommended)

Bootstrap if necessary, and then configure as follows:

```
./configure \
  --with-ssl-headers=/opt/csw/include \
  --with-ssl-lib=/opt/csw/lib \
  --with-bdb-headers=/opt/csw/bdb4/include \
  --with-bdb-lib=/opt/csw/bdb4/lib \
  LDFLAGS="-R /opt/csw/lib:/opt/csw/bdb4/lib" \
  --prefix=/opt/boxbackup
```

Note: it is recommended but not required to install Box Backup in /opt/boxbackup rather than /usr/local, using the `--prefix` option to the `configure` script.

Then follow the remaining instructions on the [general installation](GeneralInstall) page.

### Windows

Please follow the [Windows compilation instructions](CompilationOnWindows) rather than the generic ones above.

## Upgrading

Unless otherwise stated for a particular Box Backup version, both the client and server **must** be running the same software version (ie if you upgrade the server then you must also upgrade all of your clients).

Generally speaking, the data held by your backup server should be preserved when upgrading the server. Again, refer to the specific page on the version you're upgrading to for exact details. Note that even though the data might be preserved when moving up in version (eg from 0.09 to 0.10), the same is not generally true when _downgrading_ the server as the server data format will have been changed by the upgrade.

There are pages that describe specific versions below; each of those pages will give details on the main changes from the previous version as well as details on platform compatibility and upgrade details.

 * [0.11](011) - the current stable released version of Box Backup
 * [0.10](010)
 * [0.07](007)
 * [0.06](006)
 * [0.05](005)
