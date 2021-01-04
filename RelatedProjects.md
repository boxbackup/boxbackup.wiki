# Related Projects

The following are projects that extend or enhance Box Backup functionality. Please add yours to this wiki page.

## BBQ

[BBQ](https://github.com/karinushka/bbq) is a simple reference client for the BoxBackup protocol, written in Go by [@karinushka](https://github.com/karinushka). Using Go makes it more accessible to people and very easy to plug into existing frameworks, such as Go-Fuse and such. Also the command line client has neater features than the existing bbackupquery :).

## Management GUI

This is a web interface for managing a Box Backup server, under development in the Box Backup trunk as a contribution. See [WebManagementInterface](WebManagementInterface) for more details.

## Boxi

[Boxi](http://boxi.sourceforge.net) is a cross-platform frontend to Box Backup, written by Chris Wilson, that provides a GUI for configuring the bbackupd daemon, as well as comparing and restoring files from the server.

## Box Backup Explorer

[Box Backup Explorer](http://www.joonis.de/boxbackup-explorer) is a Python web server interface to Box Backup, written by Thimo Kraemer. It allows selecting files to restore and downloading them from the server, as well as account space usage on the server. 

## BoxBackup::Config

The BoxBackup::Config Perl module gives access to (some of) the Box Backup configuration files from Perl. Currently the access is read-only, and only gives access to the `accounts.txt` and `raidfile.conf` files. BBConfig can be downloaded from [CPAN](http://search.cpan.org/CPAN/authors/id/P/PT/PTHOMSEN/BoxBackup/BBConfig-0.02.tar.gz).

## bbClientStatus

Per Thomsen created bbClientStatus. It is a perl script that, externally to Box, checks when the last backup was made, for individual clients or all clients for a server. It can email results, and can also be used as an easily parseable file, for other programs to use as input. The package can be downloaded [here](http://www.reedtz.com/bbconfig/).

bbClientStatus uses the `BoxBackup::Config` package.

## Nagios plugins

If you're using [Nagios](http://www.nagios.org) to monitor your systems, these plugins might be of use to you. They check that the bbstored and bbackupd daemons are running, and to the extent possible, that they are healthy. They can be downloaded from [here](http://tinyurl.com/bpnxg), and the project web site is [here](http://www.reedtz.com/software/nagios_boxbackup.html).
