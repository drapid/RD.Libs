unit AES_GCM_AE3;
// WinZip AE-3 (AES-256-GCM) support
// Ported from mORMot2 mormot.crypt.zip.pas (TZipCryptGcm)
// Requires mormot.crypt.core / mormot.crypt.secure (USE_SYMCRYPTO)
{$I RDLibsConfig.inc}
{$I NoRTTI.inc}

interface

uses
  SysUtils,
  mormot.core.base,
  mormot.crypt.core,
  mormot.crypt.secure,
  RDGlobal;

const
  // AE-3 units are 10,000 PBKDF2 iterations. WinZip 77.2 uses 60 units = 600000
  ZIP_AE3_ITERATIONS = 600000;
  ZIP_AE3_HEADER     = 24;  // salt16 + KCV4 + counter4
  ZIP_AE3_TRAILER    = 20;  // GCM tag16 + FIN4
  // NIST SP 800-38D: at most 2^39-256 ciphertext bits per key
  ZIP_AE3_MAX_DATA   = (QWord(1) shl 36) - 32;

  ZIP_AE3_AUT: array[0..3] of Byte = (65, 85, 84, 0); // 'AUT'#0
  ZIP_AE3_DEK: array[0..3] of Byte = (68, 69, 75, 0); // 'DEK'#0
  ZIP_AE3_NCE: array[0..3] of Byte = (78, 67, 69, 0); // 'NCE'#0
  ZIP_AE3_KCV: array[0..3] of Byte = (75, 67, 86, 0); // 'KCV'#0
  ZIP_AE3_FIN: array[0..3] of Byte = (70, 73, 78, 0); // 'FIN'#0

type
  /// WinZip AE-3 AES-256-GCM context (one instance per encrypted entry)
  TAe3Ctx = record
    Gcm:       TAesGcmEngine;
    Aut:       THash256;
    Nonce:     TAesBlock;
    Header:    array[0..ZIP_AE3_HEADER-1] of Byte;
    Verified:  Boolean;
    Processed: QWord;
    Iterations: Cardinal;
  end;
  PAe3Ctx = ^TAe3Ctx;

// --- low-level helpers (HKDF-style expand from PBKDF2-SHA256 PRK) ---

procedure ZipAe3Expand(const Prk: THash256; Info: Pointer; InfoLen: Integer;
  out Value: THash256);

procedure ZipAe3Check(const Aut: THash256; out Digest: THash256);

procedure ZipAe3Fin(const Aut: THash256; const Tag: TAesBlock;
  out Digest: THash256);

// --- context API (mirrors the old fcrypt_* style) ---

/// Initialize context for encryption. Writes 24-byte header into HeaderBuf.
/// HeaderBuf must point to at least ZIP_AE3_HEADER bytes.
function Ae3EncryptInit(var ctx: TAe3Ctx; const Password: RawByteString;
  HeaderBuf: PByte): Boolean;

/// In-place AES-GCM encrypt
procedure Ae3Encrypt(var ctx: TAe3Ctx; Data: Pointer; DataLen: Integer);

/// Finalize encryption, write 20-byte trailer (GCM tag + FIN)
procedure Ae3EncryptDone(var ctx: TAe3Ctx; TrailerBuf: PByte);

/// Initialize context for decryption from the 24-byte header.
/// Returns True if password check (KCV) matches.
function Ae3DecryptInit(var ctx: TAe3Ctx; const Password: RawByteString;
  HeaderBuf: PByte): Boolean;

/// Reset GCM state for second pass (after successful Auth-only pass)
function Ae3DecryptReset(var ctx: TAe3Ctx): Boolean;

/// In-place decrypt or (AuthOnly=True) authentication-only update
procedure Ae3Decrypt(var ctx: TAe3Ctx; Data: Pointer; DataLen: Integer;
  AuthOnly: Boolean);

/// Finalize decryption, verify GCM tag + FIN. Returns True if OK.
function Ae3DecryptDone(var ctx: TAe3Ctx; TrailerBuf: PByte): Boolean;

/// Clear sensitive data
procedure Ae3Done(var ctx: TAe3Ctx);

implementation

procedure ZipAe3Expand(const Prk: THash256; Info: Pointer; InfoLen: Integer;
  out Value: THash256);
var
  h: THmacSha256;
  one: Byte;
begin
  one := 1;
  h.Init(@Prk, SizeOf(Prk));
  h.Update(Info, InfoLen);
  h.Update(@one, 1);
  h.Done(Value);
end;

procedure ZipAe3Check(const Aut: THash256; out Digest: THash256);
var
  h: THmacSha256;
begin
  h.Init(@Aut, SizeOf(Aut));
  h.Update(@ZIP_AE3_KCV, SizeOf(ZIP_AE3_KCV));
  h.Done(Digest);
end;

procedure ZipAe3Fin(const Aut: THash256; const Tag: TAesBlock;
  out Digest: THash256);
var
  h: THmacSha256;
begin
  h.Init(@Aut, SizeOf(Aut));
  h.Update(@ZIP_AE3_FIN, SizeOf(ZIP_AE3_FIN));
  h.Update(@Tag, SizeOf(Tag));
  h.Done(Digest);
end;

function Ae3Setup(var ctx: TAe3Ctx; const Password: RawByteString;
  Header: PByteArray): Cardinal;
var
  signer: TSynSigner;
  salt: RawByteString;
  prk: THash512Rec;
  dek, digest: THash256;
  info: array[0..7] of Byte;
  nonce: TAesBlock;
  checkValue: Cardinal;
begin
  ctx.Verified := False;
  if (ctx.Iterations < 320000) or
     (ctx.Iterations > 5000000) or
     (ctx.Iterations mod 10000 <> 0) then
    raise Exception.CreateFmt('AE-3: invalid work factor %d', [ctx.Iterations]);

  SetString(salt, PAnsiChar(Header), 16);
  FillZero(prk.b);
  if signer.Pbkdf2(saSha256, Password, salt, ctx.Iterations, @prk) <> 32 then
    raise Exception.Create('AE-3: PBKDF2 failed');
  FillZero(salt);

  // AUT key
  ZipAe3Expand(PHash256(@prk)^, @ZIP_AE3_AUT, 4, ctx.Aut);

  // KCV = HMAC-SHA256(AUT, 'KCV'#0)[0..3]
  ZipAe3Check(ctx.Aut, digest);
  checkValue := PCardinal(@digest)^;

  // DEK = Expand(PRK, 'DEK'#0 || counter4)
  Move(ZIP_AE3_DEK, info, 4);
  Move(Header^[20], info[4], 4);
  ZipAe3Expand(PHash256(@prk)^, @info, 8, dek);

  // Nonce = Expand(PRK, 'NCE'#0 || counter4)[0..11]
  Move(ZIP_AE3_NCE, info, 4);
  ZipAe3Expand(PHash256(@prk)^, @info, 8, digest);
  FillZero(nonce);
  Move(digest, nonce, 12);
  ctx.Nonce := nonce;

  ctx.Gcm.Done;
  if not ctx.Gcm.Init(dek, 256) or
     not ctx.Gcm.Reset(PHash128Rec(@nonce), 12) then
    raise Exception.Create('AE-3: AES-256-GCM init failed');

  ctx.Processed := 0;
  Result := checkValue;

  FillZero(digest);
  FillZero(dek);
  FillZero(nonce);
  PInt64(@info)^ := 0;
  FillZero(prk.b);
end;

function Ae3EncryptInit(var ctx: TAe3Ctx; const Password: RawByteString;
  HeaderBuf: PByte): Boolean;
var
  sha: TSha256;
  digest: THash256;
  kcv: Cardinal;
begin
  Result := False;
  ctx.Iterations := ZIP_AE3_ITERATIONS;
  // fresh 16-byte salt
  TAesPrng.Main.Fill(HeaderBuf, 16);
  // counter4 := SHA256(salt)[0..3]
  sha.Full(HeaderBuf, 16, digest);
  Move(digest, HeaderBuf[20], 4);
  kcv := Ae3Setup(ctx, Password, PByteArray(HeaderBuf));
  Move(kcv, HeaderBuf[16], 4);
  Move(HeaderBuf^, ctx.Header, ZIP_AE3_HEADER);
  FillZero(digest);
  Result := True;
end;

procedure Ae3Encrypt(var ctx: TAe3Ctx; Data: Pointer; DataLen: Integer);
begin
  if (DataLen < 0) or (QWord(DataLen) > ZIP_AE3_MAX_DATA - ctx.Processed) then
    raise Exception.Create('AE-3: GCM data limit reached');
  ctx.Processed := ctx.Processed + QWord(DataLen);
  if (DataLen <> 0) and not ctx.Gcm.Encrypt(Data, Data, DataLen) then
    raise Exception.Create('AE-3: AES-256-GCM encrypt failed');
end;

procedure Ae3EncryptDone(var ctx: TAe3Ctx; TrailerBuf: PByte);
var
  tag: TAesBlock;
  fin: THash256;
begin
  if not ctx.Gcm.Final(tag) then
    raise Exception.Create('AE-3: AES-256-GCM final failed');
  ZipAe3Fin(ctx.Aut, tag, fin);
  Move(tag, TrailerBuf^, 16);
  Move(fin, TrailerBuf[16], 4);
  FillZero(fin);
  FillZero(tag);
end;

function Ae3DecryptInit(var ctx: TAe3Ctx; const Password: RawByteString;
  HeaderBuf: PByte): Boolean;
var
  kcv: Cardinal;
begin
  ctx.Iterations := ZIP_AE3_ITERATIONS; // can be overridden from extra-field later
  kcv := Ae3Setup(ctx, Password, PByteArray(HeaderBuf));
  Result := (PCardinal(@HeaderBuf[16])^ = kcv);
  if Result then
    Move(HeaderBuf^, ctx.Header, ZIP_AE3_HEADER)
  else
    ctx.Gcm.Done;
end;

function Ae3DecryptReset(var ctx: TAe3Ctx): Boolean;
begin
  Result := ctx.Verified and
            CompareMem(@ctx.Header, @ctx.Header, ZIP_AE3_HEADER); // already stored
  ctx.Verified := False;
  if not Result then Exit;
  Result := ctx.Gcm.Reset(PHash128Rec(@ctx.Nonce), 12);
  ctx.Processed := 0;
end;

procedure Ae3Decrypt(var ctx: TAe3Ctx; Data: Pointer; DataLen: Integer;
  AuthOnly: Boolean);
begin
  if (DataLen < 0) or (QWord(DataLen) > ZIP_AE3_MAX_DATA - ctx.Processed) then
    raise Exception.Create('AE-3: GCM data limit reached');
  ctx.Processed := ctx.Processed + QWord(DataLen);
  if DataLen = 0 then Exit;
  if AuthOnly then
  begin
    if not ctx.Gcm.Auth(Data, DataLen) then
      raise Exception.Create('AE-3: AES-256-GCM auth failed');
  end
  else if not ctx.Gcm.Decrypt(Data, Data, DataLen) then
    raise Exception.Create('AE-3: AES-256-GCM decrypt failed');
end;

function Ae3DecryptDone(var ctx: TAe3Ctx; TrailerBuf: PByte): Boolean;
var
  tag: TAesBlock;
  fin: THash256;
begin
  if not ctx.Gcm.Final(tag, {andDone=}False) then
    raise Exception.Create('AE-3: AES-256-GCM final failed');
  ZipAe3Fin(ctx.Aut, tag, fin);
  Result := CompareMem(@tag, TrailerBuf, 16) and
            CompareMem(@fin, @TrailerBuf[16], 4);
  ctx.Verified := Result;
  FillZero(fin);
  FillZero(tag);
end;

procedure Ae3Done(var ctx: TAe3Ctx);
begin
  ctx.Gcm.Done;
  FillZero(ctx.Aut);
  FillZero(ctx.Nonce);
  FillChar(ctx.Header, SizeOf(ctx.Header), 0);
  ctx.Verified := False;
  ctx.Processed := 0;
end;

end.
