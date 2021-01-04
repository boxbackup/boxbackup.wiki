# Store Protocol

This protocol is for management of encrypted files, directories and block indexes (checksums) on an untrusted remote backup server. It is used by `bbackupd` and `bbackupquery` to communicate with `bbstored`, as described in the application for a registered IANA port number (which was granted: TCP port 4186). However it is normally run on the unregistered port 2201 instead.

The protocol is wrapped in TLS, which must be negotiated first. The client must authenticate to the server by providing a client certificate during this negotiation, signed by the Certificate Authority that the server trusts. The Common Name of the client's certificate must be `BACKUP-xx`, where `xx` is the hexadecimal encoding of the 32-bit account number assigned to the client by the server operator, with all leading zeroes removed.

The server verifies the CA that signed the client certificate, and that the client is trying to access the same account ID that is indicated by the common name on the certificate.

The protocol is a binary stream of messages (wrapped in TLS). After the handshake is complete, the client sends request messages to the server, and wait for a response message in reply to each one (synchronous mode). Although the client could in theory send more requests without waiting for replies (asynchronous mode), no known client currently does that.

## Code Generator

The protocol is defined by a machine-readable and human-readable text file, [BackupProtocol](https://github.com/boxbackup/boxbackup/blob/master/lib/backupstore/BackupProtocol.txt). You will likely find additional commands described in that file, which have been added since this document was written. The protocol description is parsed by [makeprotocol.pl](https://github.com/boxbackup/boxbackup/blob/master/lib/server/makeprotocol.pl.in) to generate C++ code for the client and server classes, which are used by the supplied applications and tests.

### Messages

Each message is defined by a name, a number of flags, a list of fields (with names and types), and optional constants. For example, the Login message is defined as:

```
Login		2	Command(LoginConfirmed)
	int32		ClientID
	int32		Flags
	CONSTANT	Flags_ReadOnly	1
```

Its message ID (on the wire) is 2. It is a Command message, which means that the client will wait for a reply after sending it, which must be a `LoginConfirmed` message, otherwise the client will throw an `UnexpectedReply` exception. It has two fields which are 32-bit integers (ClientID and Flags) and defines a single constant, Flags_ReadOnly, with value 1.

### Message types

Flags that can be listed on the first line include:

* Command(x): the client waits for a reply after sending this, and checks that the type of the reply message is x.
* Reply: sent by the server to the client. A message can be used as both a Command and a Reply (e.g. Finished). The same message may be a Reply for multiple Commands (e.g. Success).
* EndsConversation the server stops its read-reply loop after handling such a message.
* IsError(Type,SubType): always a reply. The client handles this by raising an exception in CheckReply().
* StreamWithCommand: causes the server to call the three-argument form of DoCommand (with the filtered stream as the third argument).

### Message classes

The generated code includes a unique message class for each message type, listing all of its fields and their types. For example the Login message generates a BackupProtocolLogin message class, which has two private fields (mClientID and mFlags), is constructed with values for them (by the sender), and these values can be retrieved (by the receiver). This message happens to be a Command/Request (a client to server message), so the sender is the client, and the receiver is the server.

```
class BackupProtocolLogin : public BackupProtocolMessage, public BackupProtocolRequest
{
public:
        BackupProtocolLogin;
        BackupProtocolLogin(const BackupProtocolLogin &rToCopy);
        ~BackupProtocolLogin();
        int GetType() const;
        enum
        {
                TypeID = 2
        };
        enum
        {
                Flags_ReadOnly = 1
        };
        std::auto_ptr<BackupProtocolMessage> DoCommand(BackupProtocolReplyable &rProtocol,
                BackupStoreContext &rContext) const; // IMPLEMENT THIS

        std::auto_ptr<BackupProtocolMessage> DoCommand(BackupProtocolReplyable &rProtocol,
                BackupStoreContext &rContext, IOStream& rDataStream) const
        {
            THROW_EXCEPTION_MESSAGE(CommonException, NotSupported,
                    "This command requires no stream parameter");
        }
        bool HasStreamWithCommand() const { return 0; }
        void SetPropertiesFromStreamData(Protocol &rProtocol);
        int32_t GetClientID() {return mClientID;}
        int32_t GetFlags() {return mFlags;}
        BackupProtocolLogin(int32_t ClientID, int32_t Flags);
        void WritePropertiesToStreamData(Protocol &rProtocol) const;
        void SetClientID(int32_t ClientID) {mClientID = ClientID;}
        void SetFlags(int32_t Flags) {mFlags = Flags;}
        virtual void LogSysLog(const char *Action) const;
        virtual void LogFile(const char *Action, FILE *file) const;
        virtual std::string ToString() const;

private:
        int32_t mClientID;
        int32_t mFlags;
};
```

### Client usage

C++ clients uses the protocol by constructing a SocketStreamTLS (to connect to the server) and then creating a BackupProtocolClient on that stream. The stream should no longer be used directly after that (at least not to read or write bytes).

```
    std::auto_ptr<SocketStream> apConn(new SocketStream);
    apConn->Open(Socket::TypeINET, "localhost", 2003);
    BackupProtocolClient protocol(apConn);
```

The client then calls Query\* methods on the BackupProtocolClient object, and gets a std::auto_ptr<message class> in reply:

```
    std::auto_ptr<TestProtocolSimpleReply> reply(protocol.QuerySimple(41));
    TEST_THAT(reply->GetValuePlusOne() == 42);
```

Messages to check the protocol version, login and logout (finish/close the connection) are in no way special, and are defined in exactly the same way as all other messages, except that a command which is defined as EndsConversation will cause the receiver to send a reply (if it is the server) and then disconnect automatically. For example:

```
Finished	4	Command(Finished)	Reply	EndsConversation
```

### Server usage

The server side, on handling a new incoming connection, constructs a BackupProtocolServer object, and calls its DoServer method:

```
void BackupProtocolServer::Connection(std::auto_ptr<SocketStream> apStream)
{
        BackupProtocolServer server(apStream);
        BackupStoreContext context;
        server.DoServer(context);
}
```

It also constructs a BackupStoreContext object, which is passed to every command handler method, and can be used to store global state, such as the identity of the logged-in user and a reference to a BackupFileSystem.

The server must also implement the DoCommand method of each message class, for example:

```
std::auto_ptr<BackupProtocolMessage> BackupProtocolLogin::DoCommand(BackupProtocolReplyable &rProtocol, BackupStoreContext &rContext) const
{
        CHECK_PHASE(Phase_Login)

        // Check given client ID against the ID in the certificate certificate
        // and that the client actually has an account on this machine
        if(mClientID != rContext.GetClientID())
        {
            BOX_WARNING("Failed login from client ID " <<
                    BOX_FORMAT_ACCOUNT(mClientID) << ": "
                    "wrong certificate for this account");
            return PROTOCOL_ERROR(Err_BadLogin);
        }

...
        // Return success
        return std::auto_ptr<BackupProtocolMessage>(new BackupProtocolLoginConfirmed(clientStoreMarker, blocksUsed, blocksSoftLimit, blocksHardLimit));
}
```

### Streaming

Some commands include an upload stream (from client to server) after their properties: those that send variable length data, such as uploading files and attributes. These are marked with a StreamWithCommand flag on the first line of the message definition in BackupProtocol.txt. The client must send a stream after these commands (and only these), and the server must read it, to keep the protocol synchronised.

The code generator creates each command class with two overloaded signatures for the `DoCommand` method:

* `std::auto_ptr<BackupProtocolMessage> DoCommand(BackupProtocolReplyable &rProtocol, BackupStoreContext &rContext) const`
* `std::auto_ptr<BackupProtocolMessage> DoCommand(BackupProtocolReplyable &rProtocol, BackupStoreContext &rContext, IOStream& rDataStream) const`

For commands with the StreamWithCommand flag, the first form is auto-generated (to raise an exception) and the second form must be provided by the server process (implemented and linked into the binary). And vice versa for commands without this flag.

For reply messages (from server to client) the protocol does not enforce whether a stream is sent after the reply. It is documented as a comment on the command. The server can choose whether to send a stream or not, but if it does then the client must read it, so the client must have enough information to know whether to do so. Therefore it's simplest if each command is always or never followed by a stream. The server sends a stream by calling SendStreamAfterCommand (on the message) before returning the reply message, and the client reads it by calling ReceiveStream (on the protocol).

## Wire protocol

If you wish to implement your own clients (e.g. without language bindings to the C++ reference implementation) you may find this wire-level description useful. It also describes the individual messages in more detail, which is probably useful in working out how to use them, especially if you don't wish to scour the C++ code for example usage.

### Message Types
  
* Handshake
* Command
* Reply 
* Error
* Stream

Since each command has its own sequence of parameters (described in detail below), you could regard each command as a distinct message type.

### Handshake message

Both sides send a Handshake immediately on connection, and then read the other side's Handshake. The message format is just a 32-byte character field:

    char mIdent[32];

The ident used by both sides is currently "Box-Backup:v=C". If either side does not recognise the ident sent by the other, it must disconnect immediately.

It is possible that the client will hang, if it connects to a server which does not reply to the Handshake message, so it should disconnect if it does not receive the server's Handshake within some reasonable time.

### Protocol messages

After the Handshake, all messages are protocol messages, of the form:

    u_int32_t       mObjSize;
    u_int32_t       mObjType;
    (followed by mObjSize bytes of data)
    (maybe followed by a stream, depending on the message type)

There is an exception to the "mObjSize bytes of data" part for Stream messages when `mObjSize` is `0xffffffff`. See the description of the Stream message below.
    
### Message opcodes

Operation codes (values of the mObjType field) are given in brackets under each message heading below (e.g. mObjType = 1).
     
### Message sequences

After handshake, the client sends Command messages to the server, and receives Reply messages from the server. For each Command message, there is a specific type of Reply message which the client expects and the server must send back:

| client message (Command)              |  expected response from server (Reply) |
| ------------------------------------- | ------------------------------ |
| Handshake                             | Handshake                      |
| Version                               | Version                        |
| Login                                 | LoginConfirmed                 |
| Finished                              | Finished                       |
| SetClientStoreMarker                  | Success                        |
| GetObject                             | Success (followed by stream)   |
| MoveObject                            | Success                        |
| GetObjectName                         | ObjectName                     |
| CreateDirectory                       | Success                        |
| ListDirectory                         | Success + stream               |
| ChangeDirAttributes                   | Success                        |
| DeleteDirectory                       | Success                        |
| UndeleteDirectory                     | Success                        |
| StoreFile + stream                    | Success                        |
| GetFile                               | Success + stream               |
| SetReplacementFileAttributes + stream | Success                        |
| DeleteFile                            | Success                        |
| GetBlockIndexByID                     | Success + stream               |
| GetBlockIndexByName                   | Success + stream               |
| GetAccountUsage                       | AccountUsage                   |
| GetIsAlive                            | IsAlive                        |

These are defined in [BackupProtocol.txt](https://github.com/boxbackup/boxbackup/blob/master/lib/backupstore/BackupProtocol.txt), where you may find other types of Command messages, and their expected Reply messages.

#### Error

Error message (mObjType = 0):

    int32           Type
    int32           SubType

Where Type is always 1000:

    CONSTANT        ErrorType                               1000

And SubType is one of:

    CONSTANT        Err_WrongVersion                        1
    CONSTANT        Err_NotInRightProtocolPhase             2
    CONSTANT        Err_BadLogin                            3
    CONSTANT        Err_CannotLockStoreForWriting           4
    CONSTANT        Err_SessionReadOnly                     5
    CONSTANT        Err_FileDoesNotVerify                   6
    CONSTANT        Err_DoesNotExist                        7
    CONSTANT        Err_DirectoryAlreadyExists              8
    CONSTANT        Err_CannotDeleteRoot                    9
    CONSTANT        Err_TargetNameExists                    10
    CONSTANT        Err_StorageLimitExceeded                11
    CONSTANT        Err_DiffFromFileDoesNotExist            12
    CONSTANT        Err_DoesNotExistInDirectory             13
    CONSTANT        Err_PatchConsistencyError               14
    CONSTANT        Err_MultiplyReferencedObject            15
    CONSTANT        Err_DisabledAccount                     16

The server can send Error messages in response to any Command, instead of the usual Reply message type for that Command.

#### Stream

Stream message (mObjType = 0xffffffff)

This type of message is sent following some command and reply messages. The receiver must know, after reading the command or reply, whether to expect a stream to follow it. If it does not, the connection may become desynchronised: the client may send another command, and read the stream instead of the response to that command, and throw an exception (ConnectionException::Protocol_UnexpectedReply) because the stream type does not match the expected response type for the command that it sent.

If the size of the stream object (mObjSize) is the special value 0xffffffff (ProtocolStream_SizeUncertain), then the length of the stream is not known by either side until the complete stream has been read. In this case, the stream consists of a series of chunks of known sizes (similar to HTTP Chunked Encoding), followed by a terminating chunk, and the receiver must read and parse all of it in order to synchronise with following messages.

If the size of the stream object is not 0xffffffff, then the receiver can simply read and discard a fixed number of bytes to resynchronise.

If the size of the stream object (mObjSize) is 0xffffffff, then the stream consists of chunks, each starting by a header byte, which indicates the length of the data in that chunk.

If the header byte is 0 (ProtocolStreamHeader_EndOfStream), then no data follows, and the stream is finished.

If the header byte is 253 (ProtocolStreamHeader_SizeIs64k), then 64*1024 bytes of data follow.

If the header byte is between 1 and 252, then the number of bytes can be determined by lookup in the following table:

| Header Byte (range of values => H) | Number of bytes (function of H) | Length of longest block |
|--------|-----------------------|------|
|0-64    |H                      |64    |
|65-96   |64 + (H-64) * 8        |320   |
|97-112  |320 + (H-96) * 16      |576   |
|113-128 |576 + (H-112) * 32     |1088  |
|129-135 |1088 + (H-128) * 64    |1536  |
|136-147 |1536 + (H-135) * 128   |3072  |
|148-159 |3072 + (H-147) * 256   |6144  |
|160-231 |6144 + (H-159) * 512   |43008 |
|232-252 |43008 + (H-231) * 1024 |64512 |
|253     |65536                  |65536 |
 
#### Version

Version message (mObjType = 1):

    int32   Version

Sent by client to server, and then server to client in response, to check version compatibility before sending Login Message.

Currently the only supported version is 1.

If the server returns a different version than the one that the client sent, the client should immediately disconnect. The server MAY return the version that the client sent, even if it supports a higher version, as long as it is confident that clients using that version of the protocol can safely talk to it. This allows rolling upgrades of all clients following a server upgrade.

#### Login

Login Message (mObjType = 2):

    int32           ClientID
    int32           Flags

The ClientID indicates the account number which the client wishes to access. This must match the account number in the Common Name of the client certificate which it presented during TLS negotiation.

Flags can currently be zero, or any combination of the flags defined in the protocol for this message:

    CONSTANT        Flags_ReadOnly  1

The ReadOnly flag indicates that the client would like a read-only connection to the server. Only one read-write connection is allowed at a time, but multiple read-only connections are allowed at any time, including when a read-write connection is already in progress. This means that read-only clients may see an inconsistent view of the store, which is changing while they are connected (because a read-write client is connected and modifying it), and they must be prepared to deal with that.

The successful reply is a LoginConfirmed message.

#### LoginConfirmed

LoginConfirmed message (mObjType = 3):

    int64           ClientStoreMarker
    int64           BlocksUsed
    int64           BlocksSoftLimit
    int64           BlocksHardLimit

The ClientStoreMarker is used to allow clients to invalidate any cached state when the store has been modified by another client. Clients which have any locally cached state should always save the current value along with that state, and check on connection that the current value (in the LoginConfirmed message) matches their saved value, and if not they should discard their cached state.

Clients which modify the store should always change the value after doing so (using the SetClientStoreMarker message), to invalidate the caches of other clients. They can change it to the current timestamp, or any value which is very unlikely to be chosen by another client. It is only necessary to do this once per connection (e.g. on the first change to the store).

The BlocksUsed, BlocksSoftLimit and BlocksHardLimit indicate the space used and available on the store. The block size is set on the server (by the `raidfile-config` command), and the client can find it using the `AccountUsage` command. The `BlocksHardLimit` is an upper bound on the `BlocksUsed`, but if more than `BlocksSoftLimit` blocks are used, the server will try to free up space (by removing deleted files, and old versions of files) to bring it back under the `BlocksSoftLimit`.

#### Finished

Finished message (mObjType = 4):

    no data fields

The client sends this as the last command. The server replies with one of the same, and then closes the connection.

#### Success

Success message (mObjType = 5):

    int64           ObjectID

The successful response to most commands. The ObjectID field is not always used, and its meaning depends on the command that it's replying to.

#### SetClientStoreMarker

SetClientStoreMarker message (mObjType = 6):

    int64           ClientStoreMarker

The client sends this to the server to set the current ClientStoreMarker. See the description of the `LoginConfirmed` message above.

#### GetObject

GetObject (mObjType = 10):

    int64           ObjectID
    # reply has stream following (if successful)



    CONSTANT        NoObject        0
    # reply has stream following, if ObjectID != NoObject

Retrieve the encrypted data stream for a file object (not directories). If the object does not exist, then older versions would return a Success object with ObjectID == 0 (NoObject) and no stream following. Newer versions return Error(Err_DoesNotExist) instead. Otherwise it returns Success, followed by a stream containing the object data. If the object is stored (on the server) as a patch from another version, then the server will reconstruct it and send the reconstructed version in the stream.

#### MoveObject

MoveObject (mObjType = 11):

    int64           ObjectID
    int64           MoveFromDirectory
    int64           MoveToDirectory
    int32           Flags
    Filename        NewFilename

    CONSTANT Flags_MoveAllWithSameName              1
    CONSTANT Flags_AllowMoveOverDeletedObject       2

Move an object (file or directory) from one directory to another, and/or rename it.

#### GetObjectName

GetObjectName (mObjType = 12):

    int64           ObjectID
    int64           ContainingDirectoryID
    CONSTANT        ObjectID_DirectoryOnly  0

    # set ObjectID to ObjectID_DirectoryOnly to only get info on the directory

Get the name and attributes of the given object.

#### ObjectName

ObjectName (mObjType = 13):

    int32           NumNameElements
    int64           ModificationTime
    int64           AttributesHash
    int16           Flags
    # NumNameElements is zero (NumNameElements_ObjectDoesntExist) if the object doesn't exist
    CONSTANT        NumNameElements_ObjectDoesntExist       0
    # a stream of Filename objects follows, if and only if NumNameElements > 0

The reply to a GetObjectName command.

#### CreateDirectory

CreateDirectory (mObjType = 20):

    int64           ContainingDirectoryID
    int64           AttributesModTime
    Filename        DirectoryName
    # stream following containing attributes

Create a new subdirectory in the given containing directory. The Success response contains the new directory's object ID.

#### ListDirectory

ListDirectory (mObjType = 21):

    int64           ObjectID
    int16           FlagsMustBeSet
    int16           FlagsNotToBeSet
    bool            SendAttributes
    CONSTANT        Flags_INCLUDE_EVERYTHING        -1
    CONSTANT        Flags_EXCLUDE_NOTHING           0
    CONSTANT        Flags_EXCLUDE_EVERYTHING        15
    CONSTANT        Flags_File                      1
    CONSTANT        Flags_Dir                       2
    CONSTANT        Flags_Deleted                   4
    CONSTANT        Flags_OldVersion                8
    CONSTANT        RootDirectory                   1

Gets the contents of a directory object. The Success response will be followed by a stream of the directory data, in which the file names and attributes are encrypted.

#### SetReplacementFileAttributes

ChangeDirAttributes (mObjType = 22):

    int64           ObjectID
    int64           AttributesModTime
    # stream following containing attributes

Changes the attributes of a directory (they are saved in the directory itself). The new attributes are not processed by the server, simplyt stored and returned with the directory itself. 

#### DeleteDirectory

DeleteDirectory (mObjType = 23):

    int64           ObjectID

#### UndeleteDirectory

UndeleteDirectory (mObjType = 24):

    int64           ObjectID

#### StoreFile

StoreFile (mObjType = 30):

    int64           DirectoryObjectID
    int64           ModificationTime
    int64           AttributesHash
    int64           DiffFromFileID          # 0 if the file is not a diff
    Filename        Filename
    # then send a stream containing the encoded file

#### GetFile

GetFile (mObjType = 31):

    int64           InDirectory
    int64           ObjectID
    # error returned if not a file, or does not exist
    # reply has stream following, containing an encoded file IN STREAM ORDER
    # (use GetObject to get it in file order)

#### SetReplacementFileAttributes

SetReplacementFileAttributes (mObjType = 32):

    int64           InDirectory
    int64           AttributesHash
    Filename        Filename
    # stream follows containing attributes

#### DeleteFile

DeleteFile (mObjType = 33):

    int64           InDirectory
    Filename        Filename
    # will return 0 if the object couldn't be found in the specified directory

#### GetBlockIndexByID

GetBlockIndexByID (mObjType = 34):

    int64           ObjectID

#### GetBlockIndexByName

GetBlockIndexByName (mObjType = 35):

    int64           InDirectory

#### GetAccountUsage

GetAccountUsage (mObjType = 40):

    # no data members

#### AccountUsage

AccountUsage (mObjType = 41):

    int64   BlocksUsed
    int64   BlocksInOldFiles
    int64   BlocksInDeletedFiles
    int64   BlocksInDirectories
    int64   BlocksSoftLimit
    int64   BlocksHardLimit
    int32   BlockSize

#### GetIsAlive

GetIsAlive (mObjType = 42):

    # no data members

A ping/keepalive request.

#### IsAlive

IsAlive (mObjType = 43):

    # no data members

A ping/keepalive response.
