# Introduction

## Rationale

One of the limitations of Box Backup has been the requirement to have a special server process (bbstored). This enables the most efficient network protocol, access to parts of files, and efficient diffing and patch uploading. However it does require users to host a server (in the cloud or at a remote location) with a lot of reliable storage (for their backups), or pay someone else to do so for them, and this is expensive and inconvenient.

Therefore we have been working on support for Amazon S3 as a backend for several years, in order to break this dependency. Amazon S3 is not especially cheap storage (although probably cheaper than renting a server with the same capacity and reliability), but much simpler to administer and use. 

The main developer's motivation/itch is to get away from having to buy, maintain, host and upgrade servers in order to backup his laptops remotely and securely.

Because of the extra flexibility introduced by these changes, it should be much easier to support other very simple backends, such as box.net, rsync.net, Google Drive, [Openstack Object Storage/Swift](https://wiki.openstack.org/wiki/Swift), SFTP, SMB (any NAS) and USB disk storage.

## Components

This support required a major effort to completely modularise the underlying storage of Box Backup (bbstored), resulting in a new interface, BackupFileSystem. It also required abstracting away the diffing algorithm, since S3 servers cannot apply patches to files for us, so we need to store forward diffs for new files, instead of applying them and storing a reverse diff to recreate the old version. It required redesigning the protocol layer so that the client (bbackupd) could incorporate all the functionality of the server (bbstored) in order to be able to manage the store (on S3) itself. Finally it required a simple but working Amazon S3 simulator in order to properly test all of this functionality, and the ability to run individual tests (with similar or identical test code) on both S3 and bbstored servers.

## Status

After many years, this work is now nearly complete and nearly ready to merge. This page describes how to use the experimental support, and these instructions will eventually be merged into the bbstored instructions (the rest of the site) to offer both choices in a logical way.

## Limitations

Although nearly ready for use, the implementation is simplistic and could benefit from extra work. Priorities will be identified and worked on, and may include:

* Robustness to signals (which can interrupt uploads).
* Ability to upload files in stages, to avoid having to start again when a large file upload fails.
* More efficient compaction of the store.
* Management of large numbers of forward diffs of files, which are not robust.
* More local caching, to avoid refetching the same data from the store repeatedly.
* More efficient fetching of partial files (e.g. block indexes for diffing).
* HTTP/1.1 support, including connection reuse (keep-alive) and chunked transfer-encoding.
* HTTPS support for transport protection (confidentiality).
* Support for other storage backends, including Amazon Glacier.
* Fully test recovery from interrupted uploads, e.g. local BackupStoreInfo not flushed to S3.

### Dependency on Amazon S3 and SimpleDB

The current implementation only works with Amazon S3 (simple storage service), although other storage providers would be relatively easy to add now, since the dependency on `bbstored` has been completely removed.

Amazon S3 only provides "eventual consistency" guarantees. This makes it impossible to use S3 to reliably lock the store against multiple users trying to write to it simultaneously, and to ensure that the client always has the latest version of critical metadata such as the refcount database file.

Therefore we use Amazon's SimpleDB service, in a way that does guarantee immediate consistency, to record locks on S3 stores, and the Client Store Marker, which versions the refcount database and allows us to detect stale copies. This service is *critical* for safe and reliable operation of S3 stores, and is therefore *mandatory*. There are no plans to change this, especially because our usage of this service is so lightweight that you should be able to stay within the free tier and incur no charges for it, whether you use S3 or any other storage backend.

# Getting Started

You will need:

* A UNIX, Windows or Mac OS box that you want to back up (that can run bbackupd already).
* An Amazon AWS account, enabled for S3 and Amazon SimpleDB, or compatible.

There is currently no setup script for S3, so please follow these steps instead.

## Amazon S3 setup

You can use the same Amazon S3 bucket (storage subdivision) for several Box Backup client (bbackupd) configurations, as long as they all use different subdirectories in that bucket. However, for flexibility, you may wish to create a bucket per configuration.

The bucket name can in theory be any DNS name, but it does need to resolve to Amazon's servers. Unless you want to use a domain that you control the DNS for, and create a DNS entry for the bucket, you might want to choose a name ending with `.s3.amazonaws.com`, for example `mylaptop.myname.s3.amazonaws.com`.

* Go to the [Amazon IAM Users](https://console.aws.amazon.com/iam/home?#/users) page.
  * Click on Add User. Call them, for example, `mylaptop`. Enable Programmatic access, but not AWS Management Console access.
  * Click "Attach existing policies directly", and then "Create Policy".
  * Use the Visual Editor and set:
    * Service: S3
    * Access Level:
      * List -> ListBucket (tick)
      * Read -> GetObject (tick)
      * Write -> PutObject (tick)
    * Resources:
      * Bucket: Add ARN, and then enter the bucket name, resulting in e.g. `arn:aws:s3:::mylaptop.myname.s3.amazonaws.com`
      * Object: Add ARN, and then:
        * Bucket name: enter the bucket name
        * Object name: Any (tick)
      * Resulting in e.g. `arn:aws:s3:::mylaptop.myname.s3.amazonaws.com/*`
    * Request conditions: select Source IP if you know that your backups will always come from one, or a few, fixed public IP addresses.
  * Click "Add additional permissions" (at the bottom) and then choose:
    * Service: SimpleDB
    * Actions: All SimpleDB actions (tick)
    * Resources: Domain -> Add ARN:
      * Region -> Any (tick)
      * Account -> Any (tick)
      * Domain name -> `boxbackup_locks`
    * Request conditions: Source IP: if selected above, enter the same value(s) here.
  * Click on the **Review Policy** button.
  * Name the new policy after your bucket.
  * Click on the **Create Policy** button.
  * Paste the name into the search box (next to Filter Policies) and check the checkbox next to it.
  * Copy and save the Access Key ID and Secret ID.
* Go to the [Amazon S3 Management Console](https://console.aws.amazon.com/s3/home) page.
* Create a new bucket. Enter your bucket name. You don't need to enable any options, such as encryption or versioning.

## Box Backup setup

Follow Step 1 of the [client configuration https://github.com/boxbackup/boxbackup/wiki/ConfiguringAClient] guide, i.e. run `bbaackupd-config`. Do not send the certificate request file anywhere, as you will not need it.

Edit the `bbackupd.conf` file created by this script (in the configuration directory, e.g. `/etc/box`), and remove the following lines:

    CertificateFile = ...
    PrivateKeyFile = ...
    TrustedCAsFile = ...

And replace them with something like this:

    StorageBackend = s3
    S3Store
    {
        HostName = <bucket name>
        Port = 80

        # You can select an endpoint here, although the latency hardly matters:
        # https://docs.aws.amazon.com/AmazonSimpleDB/latest/DeveloperGuide/Endpoints.html
        SimpleDBHostName = sdb.eu-west-1.amazonaws.com
        SimpleDBPort = 80

        # If you want multiple clients/bbackupd.confs to use the same bucket, they must all have different
        # BasePaths
        BasePath = /
        AccessKey = <the access key that you recorded earlier>
        SecretKey = <the secret key that you recorded earlier>
        CacheDirectory = <a directory to keep cached copies of remote files, with at least a few GB free>
    }

Use the `bbstoreaccounts -3 create` command to initialise the bucket:

    ./bin/bbstoreaccounts -c /path/to/bbackupd.conf -3 create mylaptop 10GB 20GB

This creates the BackupStoreInfo file and initial refcount DB, which makes the store usable by `bbackupd`.

Then run `bbackupd` from the console, with the `-D` (debug) and `-Winfo` (log at info level) options, and check that it starts backing up files. You can then interrupt it with Ctrl+C and configure the daemon to run in the background, just as you would normally (e.g. an `@reboot` line in your personal `crontab`, or install a Windows Service or Mac OS X plist launcher).