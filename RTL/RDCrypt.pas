unit RDCrypt;
{$I ..\RDLibsConfig.inc}
{$I NoRTTI.inc}

interface

uses
  SysUtils,
   {$IFDEF USE_SYMCRYPTO}
  mormot.core.base,
  mormot.crypt.ecc256r1,
  mormot.crypt.secure,
   {$ELSE !USE_SYMCRYPTO}
     {$IFDEF USE_WE_LIBS}
       //use Wolfgang Ehrhardt's}
      WEHash,
     {$ELSE systems}
      Hash,
     {$ENDIF USE_WE_LIBS}
   {$ENDIF USE_SYMCRYPTO}
  Types;

   {$IFDEF USE_SYMCRYPTO}
type
  TSHA256Digest = THash256;
   {$ELSE }
type
  /// store a 128-bit buffer
  // - e.g. an AES block
  // - consumes 16 bytes of memory
  TBlock128 = array[0..3] of cardinal;
  /// pointer to a 128-bit buffer
  PBlock128 = ^TBlock128;
     {$IFNDEF USE_WE_LIBS}
type
  TSHA256Digest = TBytes;
type
  /// store a 128-bit hash value
  // - e.g. a MD5 digest, or array[0..3] of cardinal (TBlock128)
  // - consumes 16 bytes of memory
  THash128 = array[0..15] of byte;
  /// pointer to a 128-bit hash value
  PHash128 = ^THash128;

  /// store a 160-bit hash value
  // - e.g. a SHA-1 digest, or array[0..4] of cardinal
  // - consumes 20 bytes of memory
  THash160 = array[0..19] of byte;
  /// pointer to a 160-bit hash value
  PHash160 = ^THash160;

  /// store a 192-bit hash value
  // - consumes 24 bytes of memory, or array[0..5] of cardinal
  THash192 = array[0..23] of byte;
  /// pointer to a 192-bit hash value
  PHash192 = ^THash192;

  /// store a 224-bit hash value
  // - e.g. a SHA-224 digest, or array[0..6] of cardinal
  // - consumes 28 bytes of memory
  THash224 = array[0..27] of byte;
  /// pointer to a 224-bit hash value
  PHash224 = ^THash224;

  /// store a 256-bit hash value
  // - e.g. a SHA-256 digest, a TEccSignature result, or array[0..7] of cardinal
  // - consumes 32 bytes of memory
  THash256 = array[0..31] of byte;
  /// pointer to a 256-bit hash value
  PHash256 = ^THash256;

  /// store a 512-bit hash value
  // - e.g. a SHA-512 digest, a TEccSignature result, or array[0..15] of cardinal
  // - consumes 64 bytes of memory
  THash512 = array[0..63] of byte;
  /// pointer to a 512-bit hash value
  PHash512 = ^THash512;

  /// map a 512-bit hash as an array of lower bit size values
  // - consumes 64 bytes of memory
  THash512Rec = packed record
  case integer of
  0: (
      Lo, Hi: THash256);
  1: (
      h0, h1, h2, h3: THash128);
  2: (
      d0, d1, d2, d3, d4, d5, d6, d7: Int64);
  3: (
      i0, i1, i2, i3, i4, i5, i6, i7,
      i8, i9, i10, i11, i12, i13, i14, i15: integer);
  4: (
      c0, c1, c2, c3: TBlock128);
  5: (
      b: THash512);
  6: (
      b160: THash160);
//  7: (
//      b384: THash384);
  8: (
      w: array[0..31] of word);
  9: (
      c: array[0..15] of cardinal);
  10: (
       i: array[0..7] of Int64);
  11: (
       q: array[0..7] of UInt64);
//  12: (
//       r: array[0..3] of THash128Rec);
//  13: (
//       l, h: THash256Rec);
  end;
  /// pointer to 512-bit hash map variable record
  PHash512Rec = ^THash512Rec;
  /// store several 256-bit hash map variable records
  THash512RecDynArray = array of THash512Rec;

     {$ELSE USE_WE_LIBS}
type
  /// map a 512-bit hash as an array of lower bit size values
  // - consumes 64 bytes of memory
  THash512Rec = packed record
  case integer of
  0: (
      Lo, Hi: TSHA256Digest);
  1: (
      h0, h1, h2, h3: TMD5Digest);
  2: (
      d0, d1, d2, d3, d4, d5, d6, d7: Int64);
  3: (
      i0, i1, i2, i3, i4, i5, i6, i7,
      i8, i9, i10, i11, i12, i13, i14, i15: integer);
  4: (
      c0, c1, c2, c3: TBlock128);
  5: (
      b: TSHA512Digest);
  6: (
      b160: TSHA1Digest);
//  7: (
//      b384: THash384);
  8: (
      w: array[0..31] of word);
  9: (
      c: array[0..15] of cardinal);
  10: (
       i: array[0..7] of Int64);
  11: (
       q: array[0..7] of UInt64);
//  12: (
//       r: array[0..3] of THash128Rec);
//  13: (
//       l, h: THash256Rec);
  end;
  /// pointer to 512-bit hash map variable record
  PHash512Rec = ^THash512Rec;
  /// store several 256-bit hash map variable records
  THash512RecDynArray = array of THash512Rec;
     {$ENDIF USE_WE_LIBS}

type
  /// hash algorithms available for HashFile/HashFull functions
  THashAlgo = (
    hfSHA1,
    hfSHA256,
//    hfSHA384,
//    hfSHA512,
//    hfSHA512_256,
//    hfSHA3_256,
//    hfSHA3_512,
//    hfSHA224
    hfMD5
    );

  /// set of algorithms available for HashFile/HashFull functions and TSynHasher object
  THashAlgos = set of THashAlgo;
   {$ENDIF USE_SYMCRYPTO}

  function  MD5Pass(const s: RawByteString): RawByteString;
  function  MD5Pass2(const s: RawByteString): RawByteString;
  function MD5PassH(const s: RawBytestring): RawByteString; //return HEX(MD5)
  function MD5PassHS(const s: RawBytestring): String; //return HEX(MD5)
  function MD5PassL(const s: RawBytestring): RawByteString; //return hex(MD5)

  function SHA256PassHS(const s: RawBytestring): String; //return HEX(SHA256)
  function SHA256PassLS(const s: RawBytestring): String; //return hex(SHA256)
  function SHA256URI(const s: RawBytestring): String; //return Base64(SHA256)

  function HMAC_MD5(const Text: RawByteString; Key: RawByteString): RawByteString;
  function SHA1Pass(const s: RawBytestring): RawByteString;
  function HMAC_SHA1_EX( const Data: RawByteString;
                       const Key: RawByteString ): RawByteString;

  function DigestToString(digest: TSHA256Digest): RawByteString;

  function Hash256String(const key, str: RawByteString): RawByteString;

  function SHA1toHex( const digest: RawByteString ): String;

{$IFDEF USE_SYMCRYPTO}
//  function EccCommandVerifyFile(const FileToVerify, AuthPubKey: TFileName; fileSha256: THash256): TEccValidity;
  function verifyEccSignFile(const fileName: String; sign64, publicKey: RawByteString; allowSelfSigned: Boolean = True): Boolean;
  function eccSignValidate(const sign64: RawByteString): Boolean;
{$ENDIF USE_SYMCRYPTO}

type
  TProgressFunc = function(p: real): Boolean of Object;

  function getFileMD5(const fn: String; progFunc: TProgressFunc): TBytes;
  function HashFile(const aFileName: TFileName; algo: THashAlgo): THash512Rec;

implementation
uses
 {$IFDEF MSWINDOWS}
  Windows,
 {$ENDIF MSWINDOWS}
   {$IFDEF USE_SYMCRYPTO}
  mormot.crypt.core,
  mormot.core.os,
  mormot.crypt.ecc,
  mormot.core.json,
   {$ELSE not SynCrypto}
     {$IFDEF USE_WE_LIBS}
       //use Wolfgang Ehrhardt's}
        MD5, SHA1, HMAC, HMACSHA1, HMACSHA2, SHA256,
     {$ENDIF USE_WE_LIBS}
     classes,
  {$ENDIF ~USE_SYMCRYPTO}
 {$IFDEF UNICODE}
   AnsiStrings,
//   Character,
 {$ENDIF UNICODE}
   RDBase64, RDUtils;

function MD5Pass(const s: RawBytestring): RawByteString;
var
 {$IFDEF USE_SYMCRYPTO}
  MD5Digest: TMD5Digest;
   MD5: TMD5;
  {$ELSE not SynCrypto}
     {$IFDEF USE_WE_LIBS}
       //use Wolfgang Ehrhardt's}
       MD5Digest: TMD5Digest;
       MD5Context: THashContext;
     {$ELSE USE systems}
       MD5: THashMD5;
       MD5Digest: TBytes;
     {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
begin
 {$IFDEF USE_SYMCRYPTO}
   md5.Init;
   if Length(s)>0 then
     md5.Update(s[1], length(s));
   md5.Final(MD5Digest);
  {$ELSE not SynCrypto}
     {$IFDEF USE_WE_LIBS}
      MD5Init(MD5Context);
      MD5UpdateXL(MD5Context, PAnsiChar(s), length(s));
      MD5Final(MD5Context, MD5Digest);
     {$ELSE USE_WE_LIBS}
      MD5 := THashMD5.Create;
      if Length(s)>0 then
        MD5.Update(s[1], length(s));
      MD5Digest := MD5.HashAsBytes;
     {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
  SetLength(Result, length(MD5Digest));
 {$WARN UNSAFE_CODE OFF}
//  ansiStrings.StrPLCopy(@result[1], PAnsiChar(@MD5Digest), length(MD5Digest))
//  ansiStrings.StrPLCopy(PAnsiChar(result), PAnsiChar(@MD5Digest), length(MD5Digest))
  Move(MD5Digest[0], result[1], length(MD5Digest))
 {$WARN UNSAFE_CODE ON}
//  result := copy(PChar(MD5Digest), 0, length(MD5Digest));
end;

function MD5Pass2(const s: RawBytestring): RawByteString;
var
 {$IFDEF USE_SYMCRYPTO}
   MD5Digest: TMD5Digest;
   MD5: TMD5;
  {$ELSE not SynCrypto}
     {$IFDEF USE_WE_LIBS}
       //use Wolfgang Ehrhardt's}
       MD5Digest: TMD5Digest;
       MD5Context: THashContext;
     {$ELSE USE systems}
       MD5: THashMD5;
       MD5Digest: TBytes;
     {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
begin
 {$IFDEF USE_SYMCRYPTO}
   if Length(s)>0 then
     begin
       md5.Full(@s[1], length(s), MD5Digest);
     end
    else
     begin
       MD5.Init;
       md5.Final(MD5Digest);
     end;
  {$ELSE not SynCrypto}
     {$IFDEF USE_WE_LIBS}
      MD5Init(MD5Context);
      MD5UpdateXL(MD5Context, PAnsiChar(s), length(s));
      MD5Final(MD5Context, MD5Digest);
     {$ELSE ~USE_WE_LIBS}
      MD5 := THashMD5.Create;
      if Length(s)>0 then
        MD5.Update(s[1], length(s));
      MD5Digest := MD5.HashAsBytes;
     {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}

  SetLength(Result, length(MD5Digest));
 {$WARN UNSAFE_CODE OFF}
//  ansiStrings.StrPLCopy(PAnsiChar(result), PAnsiChar(@MD5Digest), length(MD5Digest))
  Move(MD5Digest[0], result[1], length(MD5Digest))
 {$WARN UNSAFE_CODE ON}
end;

function HMAC_MD5(const Text: RawByteString; Key: RawByteString): RawByteString;
var
  ipad, opad, s: RawByteString;
  n: Integer;
//  MDContext: TMDCtx;
 {$IFDEF USE_SYMCRYPTO}
   MD5Digest: TMD5Digest;
   MD5: TMD5;
  {$ELSE not SynCrypto}
   {$IFDEF USE_WE_LIBS}
   MD5Digest: TMD5Digest;
   MD5Context: THashContext;
   {$ELSE !USE_WE_LIBS}
   MD5Digest: TBytes;
   {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
begin
  {$IF NOT DEFINED(USE_SYMCRYPTO) AND NOT DEFINED(USE_WE_LIBS)}
   if Length(Text) > 0 then
     MD5Digest := TBytes(@Text[1])
    else
     MD5Digest := NIL ;
  MD5Digest := THashMD5.GetHMACAsBytes(MD5Digest, TBytes(@Key[1]));
  SetLength(Result, length(MD5Digest));
  ansiStrings.StrPLCopy(PAnsiChar(Result), PAnsiChar(@MD5Digest), length(MD5Digest));
  {$ELSE}
 {$WARN UNSAFE_CODE OFF}
  if Length(Key) > 64 then
    Key := MD5Pass(Key);
  ipad := StringOfChar(AnsiChar(#$36), 64);
  opad := StringOfChar(AnsiChar(#$5C), 64);
  for n := 1 to Length(Key) do
  begin
    ipad[n] := AnsiChar(Byte(ipad[n]) xor Byte(Key[n]));
    opad[n] := AnsiChar(Byte(opad[n]) xor Byte(Key[n]));
  end;

 {$IFDEF USE_SYMCRYPTO}
  md5.Init;
  md5.Update(ipad[1], length(ipad));
  if Length(Text) > 0 then
    md5.Update(Text[1], length(Text));
  md5.Final(MD5Digest);
  SetLength(s, length(MD5Digest));
  {$IFNDEF FPC}SysUtils.{$ENDIF ~FPC}StrPLCopy(PAnsiChar(s), PAnsiChar(@MD5Digest), length(MD5Digest));
  md5.Init;
  md5.Update(opad[1], length(opad));
  if Length(s) > 0 then
    md5.Update(s[1], length(s));
  md5.Final(MD5Digest);
  SetLength(Result, length(MD5Digest));
  {$IFNDEF FPC}SysUtils.{$ENDIF ~FPC}StrPLCopy(PAnsiChar(Result), PAnsiChar(@MD5Digest), length(MD5Digest));
 {$ELSE !USE_SYMCRYPTO}
  MD5Init(MD5Context);
  MD5Update(MD5Context, @ipad[1], length(ipad));
  if Length(Text) > 0 then
    MD5UpdateXL(MD5Context, @Text[1], length(Text));
  MD5Final(MD5Context, MD5Digest);
  SetLength(s, length(MD5Digest));
  {$IFDEF UNICODE}ansiStrings.{$ENDIF UNICODE}StrPLCopy(PAnsiChar(s), PAnsiChar(@MD5Digest), length(MD5Digest));
  MD5Init(MD5Context);
  MD5Update(MD5Context, @opad[1], length(opad));
  if Length(s) > 0 then
    MD5UpdateXL(MD5Context, @s[1], length(s));
  MD5Final(MD5Context, MD5Digest);
  SetLength(Result, length(MD5Digest));
  {$IFDEF UNICODE}ansiStrings.{$ENDIF UNICODE}StrPLCopy(PAnsiChar(Result), PAnsiChar(@MD5Digest), length(MD5Digest));
 {$ENDIF USE_SYMCRYPTO}
 {$WARN UNSAFE_CODE ON}
  {$IFEND}
end;


function SHA1Pass(const s: RawBytestring): RawByteString;
var
  p: Pointer;
 {$IFDEF USE_SYMCRYPTO}
  SHA1: TSHA1;
  SHA1Digest: TSHA1Digest;
 {$ELSE !USE_SYMCRYPTO}
   {$IFDEF USE_WE_LIBS}
  SHA1Digest: TSHA1Digest;
   {$ELSE !USE_WE_LIBS}
  SHA1: THashSHA1;
  SHA1Digest: TBytes;
   {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
begin
  if Length(s) > 0 then
    p := @s[1]
   else
    p := NIL;
 {$IFDEF USE_SYMCRYPTO}
  SHA1.full(p, Length(s), SHA1Digest);
 {$ELSE !USE_SYMCRYPTO}
     {$IFDEF USE_WE_LIBS}
      SHA1FullXL(SHA1Digest, p, Length(s));
     {$ELSE !USE_WE_LIBS}
      SHA1 := THashSHA1.Create;
      SHA1.Update(p, Length(s));
      SHA1Digest := SHA1.HashAsBytes;
     {$ENDIF USE_WE_LIBS}
 {$ENDIF USE_SYMCRYPTO}
  SetLength(Result, length(SHA1Digest));
  {$IFNDEF FPC}SysUtils.{$ENDIF ~FPC}StrPLCopy(PAnsiChar(Result), PAnsiChar(@SHA1Digest), length(SHA1Digest));
end;
{
function HMAC_SHA1(Text, Key: RawByteString): RawByteString;
var
  ipad, opad, s: RawByteString;
  n: Integer;
//  SHA1Context: TSHA1;
  SHA1: TSHA1;
  SHA1Digest: TSHA1Digest;
begin
  if Length(Key) > 64 then
    Key := SHA1Pass(Key);
  ipad := StringOfChar(AnsiChar(#$36), 64);
  opad := StringOfChar(AnsiChar(#$5C), 64);
  for n := 1 to Length(Key) do
  begin
    ipad[n] := AnsiChar(Byte(ipad[n]) xor Byte(Key[n]));
    opad[n] := AnsiChar(Byte(opad[n]) xor Byte(Key[n]));
  end;

  SHA1.Init;
  SHA1.Update(@ipad[1], length(ipad));
  SHA1.Update(@Text[1], length(Text));
  SHA1.Final(SHA1Digest);
  SetLength(s, length(SHA1Digest));
  ansiStrings.StrPLCopy(PAnsiChar(s), PAnsiChar(@SHA1Digest), length(SHA1Digest));
  SHA1.Init;
  SHA1.Update(@opad[1], length(opad));
  SHA1.Update(@s[1], length(s));
  SHA1.Final(SHA1Digest);
  SetLength(Result, length(SHA1Digest));
  ansiStrings.StrPLCopy(PAnsiChar(Result), PAnsiChar(@SHA1Digest), length(SHA1Digest));
end;
}
function HMAC_SHA1_EX( const Data: RawByteString;
                       const Key : RawByteString ): RawByteString;
var
 {$IFDEF USE_SYMCRYPTO}
  Digest: TSHA1Digest;
 {$ELSE !USE_SYMCRYPTO}
   {$IFDEF USE_WE_LIBS}
    Digest: TSHA1Digest;
    hmac_context: THMAC_Context;
   {$ELSE !USE_WE_LIBS}
    d, k, Digest: TBytes;
   {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
begin
//   HMAC_SHA1( Data, Key, Digest);
 {$IFDEF USE_SYMCRYPTO}
   HMACSHA1( Key, Data, Digest);
 {$ELSE !USE_SYMCRYPTO}
   {$IFDEF USE_WE_LIBS}
     hmac_sha1_init(hmac_context, PAnsiChar(key), Length(key));
     hmac_sha1_updateXL(hmac_context, PAnsiChar(Data), Length(Data));
     hmac_sha1_final(hmac_context, Digest);
   {$ELSE !USE_WE_LIBS}
    d := BytesOf(Data);
    k := BytesOf(Key);
    Digest := THashSHA1.GetHMACAsBytes(d, k);
   {$ENDIF USE_WE_LIBS}
 {$ENDIF USE_SYMCRYPTO}
   SetLength( Result, SizeOf(Digest) );
   Move( digest[0], Result[1], Length(Result) );
end;

function DigestToString(digest: TSHA256Digest): RawByteString;
begin
  SetString(Result, PAnsiChar(@digest[0]), Length(digest));
end;

function Hash256String(const key, str: RawByteString): RawByteString;
var
 {$IFDEF USE_SYMCRYPTO}
  digest: TSHA256Digest;
 {$ELSE !USE_SYMCRYPTO}
   {$IFDEF USE_WE_LIBS}
    digest: TSHA256Digest;
    hmac_context: THMAC_Context;
   {$ELSE !USE_WE_LIBS}
    d, k, Digest: TBytes;
   {$ENDIF USE_WE_LIBS}
 {$ENDIF ~USE_SYMCRYPTO}
begin
 {$IFDEF USE_SYMCRYPTO}
  HMACSHA256(key, str, digest);
 {$ELSE !USE_SYMCRYPTO}
   {$IFDEF USE_WE_LIBS}
   hmac_SHA256_init(hmac_context, PAnsiChar(key), Length(key));
   hmac_SHA256_updateXL(hmac_context, PAnsiChar(str), Length(str));
   hmac_SHA256_final(hmac_context, Digest);
   {$ELSE !USE_WE_LIBS}
    d := BytesOf(str);
    k := BytesOf(Key);
    Digest := THashSHA2.GetHMACAsBytes(d, k);
   {$ENDIF USE_WE_LIBS}
 {$ENDIF USE_SYMCRYPTO}
  Result := Base64EncodeString(DigestToString(digest));
end;

   {$IFDEF USE_SYMCRYPTO}
function getFileMD5(const fn: String; progFunc: TProgressFunc): TBytes;
var
  F: THandle;
  digest: TMD5Digest;
  MD5: TMD5;
 {$IFDEF MSWINDOWS}
  fSize: TQWordRec;
 {$ENDIF MSWINDOWS}
  sz: Int64;
  fPos: UInt64;
  buf: array [1..1024*1024] of byte;
  i: integer;
begin
  for i:=0 to 15 do
    byte(digest[i]) := succ(i);
  F := FileOpenSequentialRead(fn);
  if PtrInt(F)>=0 then
    try
      md5.Init;
     {$IFDEF MSWINDOWS}
      fSize.L := GetFileSize(F, @fSize.H);
      sz := fSize.V;
     {$ELSE !MSWINDOWS}
      sz := sizeOfFile(fn);
     {$ENDIF MSWINDOWS}
      fPos := 0;
      if sz > 0 then
        repeat
          i := FileRead(F, pointer(buf[1])^, sizeof(buf));
          Inc(fPos, i);
          md5.Update(buf[1], i);
          if Assigned(progFunc) and not( progFunc((fPos / sz))) then
            exit;
        until i < sizeof(buf);
   finally
    FileClose(F);
    md5.Final(digest);
  end;
  SetLength(Result, length(digest));
  {$IFNDEF FPC}SysUtils.{$ENDIF ~FPC}StrPLCopy(PAnsiChar(Result), PAnsiChar(@digest), length(digest));
end;

function HashFile256(const aFileName: TFileName): THash256;
var
//  hasher: TSynHasher;
  hasher: TSha256;
  temp: RawByteString;
  F: THandle;
  size, tempsize: Int64;
  n, read: integer;
  rr: THash512Rec;
begin
  FillZero(result);
  if aFileName = '' then
    exit;
  n := 0;
  F := FileOpenSequentialRead(aFileName);
  if ValidHandle(F) then
  try
//    hasher.Init(hfSHA256);
    hasher.Init;
    size := FileSize(F);
    tempsize := 1 shl 20; // 1MB temporary buffer for reading
    if tempsize > size then
      tempsize := size;
    SetLength(temp, tempsize);
    dec(n);
    while size > 0 do
    begin
      read := FileRead(F, temp[1], tempsize);
      if read <= 0 then
        exit;
      hasher.Update(@temp[1], read);
      dec(size, read);
    end;
    hasher.Final(rr.Lo);
     result := rr.Lo;
  finally
    FileClose(F);
  end;
end;

function HashFile(const aFileName: TFileName; algo: THashAlgo): THash512Rec;
var
  hasher: TSynHasher;
  temp: RawByteString;
  F: THandle;
  size, tempsize: Int64;
  n, read: integer;
  //rr: THash512Rec;
begin
  FillZero(result.b);
  if aFileName = '' then
    exit;
  n := 0;
  F := FileOpenSequentialRead(aFileName);
  if ValidHandle(F) then
  try
    hasher.Init(algo);
    size := FileSize(F);
    tempsize := 1 shl 20; // 1MB temporary buffer for reading
    if tempsize > size then
      tempsize := size;
    SetLength(temp, tempsize);
    dec(n);
    while size > 0 do
    begin
      read := FileRead(F, pointer(temp)^, tempsize);
      if read <= 0 then
        exit;
      hasher.Update(pointer(temp), read);
      dec(size, read);
    end;
    hasher.Final(Result);
  finally
    FileClose(F);
  end;
end;
   {$ELSE NOT USE_SYMCRYPTO}
   {$IFDEF USE_WE_LIBS}
function getFileMD5(const fn: String; progFunc: TProgressFunc): TBytes;
var
  digest: TMD5Digest;
//  context: TMD5Context;
  context: THashContext;
  fs: Tfilestream;
  buf: array [1..16*1024] of byte;
  i: integer;
  pos, size: UInt64;
begin
  fs := TFileStream.create(fn, fmOpenRead+fmShareDenyWrite);
  for i:=0 to 15 do
    byte(digest[i]) := succ(i);
  MD5init(context);
  pos := 0;
  size := fs.size;
  try
     if size > 0 then
      repeat
        i := fs.Read(buf, sizeof(buf));
        inc(pos, i);
    //    MD5updateBuffer(context, @buf, i);
        if i > 0 then
          MD5Update(context, @buf, i);
        if Assigned(progFunc) and not progFunc(0.0+pos / size) then
          exit;
      until i < sizeof(buf);
   finally
      fs.free;
//      MD5final(digest, context);
      MD5final(context, digest);
//      for i:=0 to 15 do
//        result := result + intToHex(byte(digest[i]), 2);
  end;
  SetLength(Result, length(digest));
  {$IFDEF UNICODE}ansiStrings.{$ENDIF UNICODE}StrPLCopy(PAnsiChar(Result), PAnsiChar(@digest), length(digest));
end;

{$IFNDEF USE_MORMOT}
function GetFileSizeEx(hFile: THandle; var FileSize: Int64): BOOL;
  stdcall; external kernel32;
{$ENDIF USE_MORMOT}

function HashFile(const aFileName: TFileName; algo: THashAlgo): THash512Rec;
var
  temp: RawByteString;
  F: THandle;
  size, tempsize: Int64;
  read: integer;
  err: Word;
begin
  FillMemory(@result.b, SizeOf(result.b), 0);
  if aFileName = '' then
    exit;
//  n := 0;
  F := FileOpenSequentialRead(aFileName);
  if F<>0 then
  try
//    hasher.Init(algo);
    GetFileSizeEx(F, size);
    tempsize := 1 shl 20; // 1MB temporary buffer for reading
    if tempsize > size then
      tempsize := size;
    SetLength(temp, tempsize);
    if algo = hfSHA256 then
     SHA256File(aFileName, result.Lo, temp[1], tempsize, err)
    else if algo = hfSHA1 then
     SHA1File(aFileName, result.b160, temp[1], tempsize, err)
    else if algo = hfMD5 then
     md5File(aFileName, result.h0, temp[1], tempsize, err)
      ;
  finally
    FileClose(F);
  end;
end;
   {$ELSE !USE_WE_LIBS}
function getFileMD5(const fn: String; progFunc: TProgressFunc): TBytes;
var
  digest: TBytes;
  md5: THashMD5;
  fs: Tfilestream;
  buf: array [1..16*1024] of byte;
  i: integer;
  pos, size: UInt64;
begin
  fs := TFileStream.create(fn, fmOpenRead+fmShareDenyWrite);
  for i:=0 to 15 do
    byte(digest[i]) := succ(i);
  md5 := THashMD5.Create;
  pos := 0;
  size := fs.size;
  try
     if size > 0 then
      repeat
        i := fs.Read(buf, sizeof(buf));
        inc(pos, i);
    //    MD5updateBuffer(context, @buf, i);
        if i > 0 then
          md5.Update(buf, i);
        if Assigned(progFunc) and not progFunc(0.0+pos / size) then
          exit;
      until i < sizeof(buf);
   finally
      fs.free;
      digest := MD5.HashAsBytes;
  end;
  SetLength(Result, length(digest));
  ansiStrings.StrPLCopy(PAnsiChar(Result), PAnsiChar(@digest), length(digest));
end;
   {$ENDIF USE_WE_LIBS}
   {$ENDIF USE_SYMCRYPTO}

function MD5PassH(const s: RawBytestring): RawByteString;
var
  digest: RawBytestring;
  i: Integer;
begin
  Result := '';
  digest := MD5Pass2(s);
  if length(digest) > 0 then
    for i:=1 to length(digest) do
      result := result + IntToHexA(byte(digest[i]), 2);
end;

function MD5PassL(const s: RawBytestring): RawByteString;
var
  digest: RawBytestring;
  i: Integer;
begin
  Result := '';
  digest := MD5Pass2(s);
  if length(digest) > 0 then
    for i:=1 to length(digest) do
      result := result + IntToHexAL(byte(digest[i]), 2);
end;

function MD5PassHS(const s: RawBytestring): String; //return HEX(MD5)
var
  digest: RawBytestring;
  i: Integer;
begin
  Result := '';
  digest := MD5Pass2(s);
  //Result := BinToHex(digest);
  //ToDo - remove concatenation.
  if length(digest) > 0 then
    for i:=1 to length(digest) do
      result := result + intToHex(byte(digest[i]), 2);
end;

function SHA256PassHS(const s: RawBytestring): String; //return HEX(SHA256)
var
{$IFDEF USE_SYMCRYPTO}
  SHA: TSHA256;
{$ENDIF USE_SYMCRYPTO}
  Digest: TSHA256Digest;
//var
//  digest: RawBytestring;
  b: Byte;
begin
  Result := '';
{$IFDEF USE_SYMCRYPTO}
  SHA.Full(pointer(s), length(s), Digest);
{$ELSE !USE_SYMCRYPTO}
  SHA256Full(Digest, PAnsiChar(s), length(s));
{$ENDIF USE_SYMCRYPTO}

//  digest := SHA256(s);
//  if length(digest) > 0 then
    for b in digest do
      result := result + intToHex(Byte(b), 2);
end;

function SHA256PassLS(const s: RawBytestring): String; //return hex(SHA256)
var
{$IFDEF USE_SYMCRYPTO}
  SHA: TSHA256;
{$ENDIF USE_SYMCRYPTO}
  Digest: TSHA256Digest;
  b: Byte;
begin
  Result := '';
{$IFDEF USE_SYMCRYPTO}
  SHA.Full(pointer(s),length(s),Digest);
{$ELSE !USE_SYMCRYPTO}
  SHA256Full(Digest, PAnsiChar(s), length(s));
{$ENDIF USE_SYMCRYPTO}

//  digest := SHA256(s);
//  if length(digest) > 0 then
    for b in digest do
      result := result + LowerCase(IntToHex(Byte(b), 2));
end;

function SHA256URI(const s: RawBytestring): String; //return Base64(SHA256)
var
{$IFDEF USE_SYMCRYPTO}
  SHA: TSHA256;
{$ENDIF USE_SYMCRYPTO}
  Digest: TSHA256Digest;
  b: Byte;
begin
  Result := '';
{$IFDEF USE_SYMCRYPTO}
  SHA.Full(pointer(s),length(s),Digest);
  Result := RawToBase64(@Digest, 32, True);
{$ELSE !USE_SYMCRYPTO}
  SHA256Full(Digest, PAnsiChar(s), length(s));
  Result := Base64uriEncode(PByte(@Digest), 32);
{$ENDIF USE_SYMCRYPTO}
end;

// converts SHA1 digest into a hex-string

function SHA1toHex( const digest: RawByteString ): String;
var  i: Integer;
begin
   Result := '';
   for i:=1 to length(digest) do
     Result := Result + inttohex( ord( digest[i] ), 2 );
   Result := LowerCase( Result );
end;

{$IFDEF USE_SYMCRYPTO}

function EccCommandVerifyFile(fileSha256: THash256; const sign64: RawByteString; const AuthPubKey: RawByteString): TEccValidity;
//const
  //AuthBase64: String = '';
var
  auth: TEccCertificate;
  cert: TEccSignatureCertified;
begin
  cert := TEccSignatureCertified.CreateFromBase64(sign64);
  try
    if not cert.Check then
    begin
      result := ecvInvalidSignature;
      exit;
    end;
    auth := TEccCertificate.Create;
    try
//      if auth.FromAuth(AuthPubKey, AuthBase64, cert.AuthoritySerial) then
      if auth.FromBase64(AuthPubKey) then
        begin
          result := cert.Verify(auth, fileSha256);
        end
      else
        result := ecvUnknownAuthority;
    finally
      auth.Free;
    end;
  finally
    cert.Free;
  end;
end;

function verifyEccSignFile(const fileName: String; sign64, publicKey: RawByteString; allowSelfSigned: Boolean = True): Boolean;
var
  v: TEccValidity;
  hash: TSha256Digest;
//  sign64: RawByteString;
  pub64: RawByteString;
begin
  if not FileExists(fileName) then
    Exit(False);
  hash := HashFile256(fileName);
//  if FileExists(sigFileName) then
//    sign64 := StringFromFile(sigFileName);
  pub64 := JsonDecode(PUTF8Char(publicKey), 'Base64', nil, true);
  v := EccCommandVerifyFile(hash, sign64, pub64);
  Result := (v = ecvValidSigned) or (allowSelfSigned and (v = ecvValidSelfSigned));
end;

function eccSignValidate(const sign64: RawByteString): Boolean;
var
  cert: TEccSignatureCertified;
begin
  try
    cert := TEccSignatureCertified.CreateFromBase64(sign64);
    try
      Result := cert.Check;
    finally
     cert.Free;
    end;
   except
    Result := False;
  end;
end;
{$ENDIF USE_SYMCRYPTO}


end.
