# Compiling and Installing Box Backup from Source

If none of the more specific instructions given on the [Installation](Installation) page apply, then you may be able to adapt these general installation instructions to your system.

## Before You Start

Firstly, check that all the clocks on your clients, servers and signing machines are accurate and in sync. A disagreement in time between a client and a server is the biggest cause of installation difficulties, as the times in the generated certificates will cause login failures if the start date is in the future.

## Box Backup Compilation and Installation

If you have problems with detection or compilation that relate to OpenSSL, please check the [OpenSSL Notes](OpenSSLNotes).

You will need to install at least Git, a C++ compiler, Make, Autoconf, Automake, Zlib and OpenSSL (libraries and headers). Then run:

```
git clone https://github.com/boxbackup/boxbackup.git
# git checkout <branch> if required
cd boxbackup
./bootstrap
./configure
make
```

The server and client will be built and packaged up for installation on this machine, or ready to be transferred as tar files to another (sufficiently similar) machine for installation.

This builds two parcels of binaries and scripts, `backup-client` and `backup-server`. The generated installation scripts assumes you want everything installed in `/usr/local/sbin`.

Optionally, type the following to run all of the included tests:

```
make test
```

## Local Installation

Following compilation, you can use the following command to install the backup client on the local machine:

```
make install-backup-client
```

## Remote Installation

In the `parcels` directory, there are tar files for each parcel. The name reflects the version and platform you have built it for.

Transfer this tar file to the remote server, and unpack it, then run the install script. For example:

```
tar xvzf boxbackup-0.00-backup-server-OpenBSD.tgz
cd boxbackup-0.00-backup-server-OpenBSD
./install-backup-server
```

## Configuration Options

You can use arguments to the `configure` script to adjust the compile and link lines in the generated Makefiles, should this be necessary for your platform. The configure script takes the usual GNU `autoconf` arguments; a full list of which can be obtained with `--help`. Additional options for Box Backup include:

 * **--enable-gnu-readline**. Use GNU readline if present. Linking Box Backup against GNU readline may create licence implications if you then distribute the binaries. libeditline is also supported as a safe alternative, and is used by default if available.
 * **--disable-largefile**. Omit support for large files
 * **--with-bdb-headers=DIR**. Specify Berkeley DB headers location
 * **--with-bdb-lib=DIR**. Specify Berkeley DB library location
 * **--with-random=FILE**. Use FILE as random number seed (normally auto-detected)
 * **--with-tmp-dir=DIR**. Directory for temporary files (normally /tmp)

See [OpenSSLNotes](OpenSSLNotes) for the OpenSSL-specific options.

## Tests

There are a number of unit tests provided. Generally you would run the entire test suite, first in debug mode and then in release mode:

```
./runtest.pl ALL
./runtest.pl ALL release
```

The `runtest.pl` script will compile and run the tests. The first argument is the test name, and the second the type of build. Use `ALL` as a test name to run all the tests.

The output from the tests can be hard to separate when using this script. If you're developing, porting or trying out new things, it might be better to use the following scheme:

```
cd test/bbackupd
make
cd ../../debug/test/bbackupd
./t
```

or, in release mode:

```
cd test/bbackupd
make -D RELEASE
cd ../../release/test/bbackupd
./t
```

(use `RELEASE=1` with GNU make)

It is often convenient to use two windows, one for compilation, and one for running tests.

## Finishing the Installation

To get Box Backup to do something useful, [configure the server](ConfiguringAServer), and then [configure the clients](ConfiguringAClient).