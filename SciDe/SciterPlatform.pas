{ Cross-platform types and dynamic loader for the Sciter Pascal bindings.
  On Windows the units keep using the Windows unit directly.
  On Linux/macOS this unit replaces it: cdecl + dlopen, not stdcall + LoadLibrary. }
{$IFDEF FPC}
  {$MODE DELPHI}{$H+}
{$ENDIF}
unit SciterPlatform;

interface

{$IFDEF MSWINDOWS}
uses
  Windows;
{$ELSE}
uses
  SysUtils, Types;

const
  RTLD_LAZY   = $00001;
  RTLD_NOW    = $00002;
  RTLD_GLOBAL = $00100;
  RTLD_LOCAL  = 0;

  MB_OK      = 0;
  WM_DESTROY = $0002;

type
  { 32-bit Windows-sized integers. Sciter structs use these on every OS.
    Byte/Word already exist in the system unit; do not redeclare them. }
  LONG = LongInt;
  BOOL = LongBool;
  UINT = Cardinal;
  DWORD = Cardinal;
  HRESULT = LongInt;
  TDispID = LongInt;
  PUINT = ^UINT;

  HWND = type NativeUInt;
  HDC = type NativeUInt;
  HMODULE = type NativeUInt;
  HBITMAP = type NativeUInt;
  HFONT = type NativeUInt;
  WPARAM = NativeUInt;
  LPARAM = NativeInt;
  LRESULT = NativeInt;
  UINT_PTR = NativeUInt;
  INT_PTR = NativeInt;
  LPCWSTR = PWideChar;
  LPWSTR = PWideChar;
  LPCSTR = PAnsiChar;
  LPVOID = Pointer;
  LPCBYTE = PByte;
  POleStr = PWideChar;
{
  TPoint = record
    X, Y: LONG;
  end;

  TSize = record
    cx, cy: LONG;
  end;
}
  { Windows MSG, kept so SciterTranslateMessage has the same layout. }
  TMsg = record
    hwnd: HWND;
    message: UINT;
    wParam: WPARAM;
    lParam: LPARAM;
    time: DWORD;
    pt: TPoint;
  end;
{
  TRect = record
  private
    function GetWidth: LONG;
    procedure SetWidth(const Value: LONG);
    function GetHeight: LONG;
    procedure SetHeight(const Value: LONG);
  public
    property Width: LONG read GetWidth write SetWidth;
    property Height: LONG read GetHeight write SetHeight;
    case Integer of
      0: (Left, Top, Right, Bottom: LONG);
      1: (TopLeft, BottomRight: TPoint);
  end;
}
  SYSTEMTIME = record
    wYear, wMonth, wDayOfWeek, wDay: WORD;
    wHour, wMinute, wSecond, wMilliseconds: WORD;
  end;
{
  FILETIME = record
    dwLowDateTime: DWORD;
    dwHighDateTime: DWORD;
  end;
  TFileTime = FILETIME;
}
  TExcepInfo = record
    wCode: WORD;
    wReserved: WORD;
    bstrSource: WideString;
    bstrDescription: WideString;
    bstrHelpFile: WideString;
    dwHelpContext: LONG;
    pvReserved: Pointer;
    pfnDeferredFillIn: Pointer;
    scode: HRESULT;
  end;

  PDispParams = ^TDispParams;
  TDispParams = record
    rgvarg: Pointer;
    rgdispidNamedArgs: Pointer;
    cArgs: LONG;
    cNamedArgs: LONG;
  end;

  { Same method order as COM IDispatch. Calling convention matches the
    method implementations in SciterJSAPI (cdecl on non-Windows). }
  IDispatch = interface(IUnknown)
    ['{00020400-0000-0000-C000-000000000046}']
    function GetTypeInfoCount(out Count: Integer): HRESULT; cdecl;
    function GetTypeInfo(Index, LocaleID: Integer; out TypeInfo): HRESULT; cdecl;
    function GetIDsOfNames(const IID: TGUID; Names: Pointer; NameCount, LocaleID: Integer; DispIDs: Pointer): HRESULT; cdecl;
    function Invoke(DispID: Integer; const IID: TGUID; LocaleID: Integer; Flags: Word;
      var Params; VarResult, ExcepInfo, ArgErr: Pointer): HRESULT; cdecl;
  end;

const
  S_OK                  = HRESULT(0);
  S_FALSE               = HRESULT(1);
  E_NOTIMPL             = HRESULT($80004001);
  E_FAIL                = HRESULT($80004005);
  DISP_E_MEMBERNOTFOUND = HRESULT($80020003);
  DISP_E_BADPARAMCOUNT  = HRESULT($8002000E);
  DISP_E_EXCEPTION      = HRESULT($80020009);
  { Delphi name. Free Pascal exposes the same code as varLongWord. }
  varUInt32             = $0013;

function LoadLibrary(Name: PWideChar): HMODULE;
function GetProcAddress(Module: HMODULE; ProcName: PAnsiChar): Pointer;
function FreeLibrary(Module: HMODULE): BOOL;
function SciterLastLoadError: string;

procedure OutputDebugString(Msg: PChar);
procedure OutputDebugStringA(Msg: PAnsiChar);
function MessageBox(hWnd: HWND; lpText, lpCaption: PChar; uType: Cardinal): Integer;

procedure VariantTimeToSystemTime(Time: Double; var SysTime: SYSTEMTIME);
procedure SystemTimeToVariantTime(const SysTime: SYSTEMTIME; var Time: Double);
procedure SystemTimeToFileTime(const SysTime: SYSTEMTIME; var FileTime: FILETIME);
procedure FileTimeToSystemTime(const FileTime: TFileTime; var SysTime: SYSTEMTIME);
function StringToOleStr(const S: string): PWideChar;

var
  SciterLoadError: string = '';
{$ENDIF}

implementation

{$IFNDEF MSWINDOWS}
uses
  dynlibs;

{
function TRect.GetWidth: LONG;
begin
  Result := Right - Left;
end;

procedure TRect.SetWidth(const Value: LONG);
begin
  Right := Left + Value;
end;

function TRect.GetHeight: LONG;
begin
  Result := Bottom - Top;
end;

procedure TRect.SetHeight(const Value: LONG);
begin
  Bottom := Top + Value;
end;
}
function SciterLastLoadError: string;
begin
  Result := SciterLoadError;
end;

function LoadLibrary(Name: PWideChar): HMODULE;
var
  Path, Alt: UnicodeString;
  Handle: TLibHandle;
begin
  Result := 0;
  SciterLoadError := '';
  if Name = nil then
  begin
    SciterLoadError := 'empty library name';
    Exit;
  end;
  Path := StringReplace(WideString(Name), '\', '/', [rfReplaceAll]);
  Handle := dynlibs.LoadLibrary(Path);
  if Handle = NilHandle then
  begin
    Alt := ExtractFilePath(ParamStr(0)) + Path;
    if Alt <> Path then
      Handle := dynlibs.LoadLibrary(Alt);
  end;
  if Handle = NilHandle then
  begin
    SciterLoadError := string(GetLoadErrorStr);
    if SciterLoadError = '' then
      SciterLoadError := 'dlopen failed';
    Exit;
  end;
  Result := HMODULE(NativeUInt(Handle));
end;

function GetProcAddress(Module: HMODULE; ProcName: PAnsiChar): Pointer;
begin
  if (Module = 0) or (ProcName = nil) then
    Exit(nil);
  Result := dynlibs.GetProcAddress(TLibHandle(Module), AnsiString(ProcName));
end;

function FreeLibrary(Module: HMODULE): BOOL;
begin
  if Module = 0 then
    Exit(False);
  Result := dynlibs.FreeLibrary(TLibHandle(Module));
end;

procedure OutputDebugString(Msg: PChar);
begin
  if Msg <> nil then
    Writeln(ErrOutput, string(Msg));
end;

procedure OutputDebugStringA(Msg: PAnsiChar);
begin
  if Msg <> nil then
    Writeln(ErrOutput, string(AnsiString(Msg)));
end;

function MessageBox(hWnd: HWND; lpText, lpCaption: PChar; uType: Cardinal): Integer;
begin
  if lpCaption <> nil then
    Write(ErrOutput, string(lpCaption), ': ');
  if lpText <> nil then
    Writeln(ErrOutput, string(lpText))
  else
    Writeln(ErrOutput);
  Result := 0;
end;

procedure VariantTimeToSystemTime(Time: Double; var SysTime: SYSTEMTIME);
var
  Y, M, D, H, N, S, MS: Word;
begin
  DecodeDate(Time, Y, M, D);
  DecodeTime(Time, H, N, S, MS);
  SysTime.wYear := Y;
  SysTime.wMonth := M;
  SysTime.wDay := D;
  SysTime.wDayOfWeek := DayOfWeek(Time) - 1;
  SysTime.wHour := H;
  SysTime.wMinute := N;
  SysTime.wSecond := S;
  SysTime.wMilliseconds := MS;
end;

procedure SystemTimeToFileTime(const SysTime: SYSTEMTIME; var FileTime: FILETIME);
var
  DT, Epoch: TDateTime;
  Ticks: Int64;
begin
  DT := EncodeDate(SysTime.wYear, SysTime.wMonth, SysTime.wDay) +
        EncodeTime(SysTime.wHour, SysTime.wMinute, SysTime.wSecond, SysTime.wMilliseconds);
  Epoch := EncodeDate(1601, 1, 1);
  Ticks := Round((DT - Epoch) * 86400.0 * 10000000.0);
  FileTime.dwLowDateTime := DWORD(Ticks and $FFFFFFFF);
  FileTime.dwHighDateTime := DWORD((Ticks shr 32) and $FFFFFFFF);
end;

procedure SystemTimeToVariantTime(const SysTime: SYSTEMTIME; var Time: Double);
begin
  Time := EncodeDate(SysTime.wYear, SysTime.wMonth, SysTime.wDay) +
          EncodeTime(SysTime.wHour, SysTime.wMinute, SysTime.wSecond, SysTime.wMilliseconds);
end;

procedure FileTimeToSystemTime(const FileTime: TFileTime; var SysTime: SYSTEMTIME);
var
  Ticks: Int64;
  DT: TDateTime;
  Y, M, D, H, N, S, MS: Word;
begin
  Ticks := Int64(FileTime.dwLowDateTime) or (Int64(FileTime.dwHighDateTime) shl 32);
  DT := EncodeDate(1601, 1, 1) + (Ticks / (86400.0 * 10000000.0));
  DecodeDate(DT, Y, M, D);
  DecodeTime(DT, H, N, S, MS);
  SysTime.wYear := Y;
  SysTime.wMonth := M;
  SysTime.wDay := D;
  SysTime.wDayOfWeek := DayOfWeek(DT) - 1;
  SysTime.wHour := H;
  SysTime.wMinute := N;
  SysTime.wSecond := S;
  SysTime.wMilliseconds := MS;
end;

function StringToOleStr(const S: string): PWideChar;
var
  W: WideString;
begin
  W := WideString(S);
  GetMem(Result, (Length(W) + 1) * SizeOf(WideChar));
  if Length(W) > 0 then
    Move(PWideChar(W)^, Result^, Length(W) * SizeOf(WideChar));
  Result[Length(W)] := #0;
end;
{$ENDIF}

end.
