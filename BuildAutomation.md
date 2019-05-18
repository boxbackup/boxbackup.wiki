# Build Automation

We use continuous integration to test new commits before merging them to the master branch. This should ensure that the master branch always passes all of our tests, and is of sufficient quality for a release. We do not plan to make any specific numbered version releases any more, since the master branch is always of release quality.

Every commit is tested using the following three Continuous Integration services:

* [Travis](https://travis-ci.org/boxbackup/boxbackup/builds) for Linux (Ubuntu LTS) and Mac OS X builds and tests (Autoconf and CMake).
* [AppVeyor](https://ci.appveyor.com/project/qris/boxbackup/history) for Windows builds and tests, and [binary releases and installers](WindowsClientReleases) (CMake only).
* [Buildbot](http://builds.boxbackup.org/builders) for Linux (CentOS, Debian, Ubuntu), FreeBSD, SmartOS and Mac OS X builds and tests (Autoconf only).

The current status of the Master branch is:

| Build | Status |
| --- | --- |
| Travis | [![](https://api.travis-ci.org/boxbackup/boxbackup.svg?branch=master)](https://travis-ci.org/boxbackup/boxbackup) |
| AppVeyor | [![](https://ci.appveyor.com/api/projects/status/ussek6c8mvgxqj2k/branch/master?svg=true)](https://ci.appveyor.com/project/qris/boxbackup/branch/master) |
| CentOS 6 | [![](http://builds.boxbackup.org/png?builder=CentOS%206%20amd64%20master)](http://builds.boxbackup.org/builders/CentOS%206%20amd64%20master) |
| CentOS 7 | [![](http://builds.boxbackup.org/png?builder=CentOS%207%20amd64%20master)](http://builds.boxbackup.org/builders/CentOS%207%20amd64%20master) |
| Debian Jessie | [![](http://builds.boxbackup.org/png?builder=Debian%20Jessie%20amd64%20master)](http://builds.boxbackup.org/builders/Debian%20Jessie%20amd64%20master) |
| Debian Stretch | [![](http://builds.boxbackup.org/png?builder=Debian%20Stretch%20LibSSL%201.1%20amd64%20master)](http://builds.boxbackup.org/builders/Debian%20Stretch%20LibSSL%201.1%20amd64%20master) |

Our GitHub settings require that each pull request compiles and passes all of our test suite on all of our supported platforms (all of the above except for SmartOS) before being merged to the master branch.

The configuration files for [Travis](https://github.com/boxbackup/boxbackup/blob/master/.travis.yml) and [AppVeyor](https://github.com/boxbackup/boxbackup/blob/master/appveyor.yml) are stored in our main Git repository, and can be used as guides for how to build the software, [particularly on Windows where it's quite complicated](CompileWithVisualC).
