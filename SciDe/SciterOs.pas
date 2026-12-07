{ Non-Windows stand-ins for the Win32 types and loader helpers used by
  the Sciter bindings. Windows builds keep using the Windows unit and
  never reference this one.

  Type sizes follow the Sciter C headers (sciter-x-primitives.h):
    SBOOL     = int          (4 bytes, not a Pascal Boolean)
    UINT      = unsigned int
    WCHAR     = char16_t     (FPC WideChar)
    UINT_PTR  = size_t
    WPARAM    = UINT_PTR
    LPARAM    = pointer-sized signed
    LRESULT   = long         (pointer-sized on LP64)
    HWINDOW   = GtkWidget* / NSView* / void*
  The engine is libsciter-gtk.so (windowed) or libsciter.so (windowless). }
unit SciterOs;

{$I sciter_cc.inc}

interface

uses
  SysUtils, Classes, Types;

const
  RTLD_LAZY   = 1;
{$IFDEF DARWIN}
  RTLD_GLOBAL = 8;
{$ELSE}
  RTLD_GLOBAL = $100;
{$ENDIF}

  MB_OK = 0;

  WM_CREATE      = $0001;
  WM_DESTROY     = $0002;
  WM_SIZE        = $0005;
  WM_SETFOCUS    = $0007;
  WM_KILLFOCUS   = $0008;
  WM_PAINT       = $000F;
  WM_CLOSE       = $0010;
  WM_KEYDOWN     = $0100;
  WM_KEYUP       = $0101;
  WM_CHAR        = $0102;
  WM_SYSKEYDOWN  = $0104;
  WM_SYSKEYUP    = $0105;
  WM_SYSCHAR     = $0106;
  WM_MOUSEMOVE   = $0200;
  WM_LBUTTONDOWN = $0201;
  WM_LBUTTONUP   = $0202;
  WM_RBUTTONDOWN = $0204;
  WM_RBUTTONUP   = $0205;
  WM_MBUTTONDOWN = $0207;
  WM_MBUTTONUP   = $0208;
  WM_MOUSEWHEEL  = $020A;
  WM_GETDLGCODE  = $0087;

  S_OK    = HRESULT(0);
  S_FALSE = HRESULT(1);
  E_NOTIMPL     = HRESULT($80004001);
  E_NOINTERFACE = HRESULT($80004002);
  E_FAIL        = HRESULT($80004005);
  DISP_E_UNKNOWNNAME     = HRESULT($80020006);
  DISP_E_MEMBERNOTFOUND  = HRESULT($80020003);
  DISP_E_BADPARAMCOUNT   = HRESULT($8002000E);
  DISP_E_EXCEPTION       = HRESULT($80020009);

type
  HWND = PtrUInt;
  //HMODULE = Pointer;
  HMODULE = Classes.HModule;
  HDC = Pointer;
  HINSTANCE = Pointer;

  BOOL = LongBool;
  UINT = Cardinal;
  INT = Integer;
  DWORD = Cardinal;
  LONG = LongInt;
  ULONG = Cardinal;

  LRESULT = PtrInt;
  WPARAM = PtrUInt;
  LPARAM = PtrInt;
  UINT_PTR = PtrUInt;
  INT_PTR = PtrInt;

  LPCWSTR = PWideChar;
  LPWSTR = PWideChar;
  LPCSTR = PAnsiChar;
  LPSTR = PAnsiChar;
  LPCBYTE = PByte;
  LPVOID = Pointer;
  PUINT = ^UINT;
{
  TFileTime = record
    dwLowDateTime: DWORD;
    dwHighDateTime: DWORD;
  end;
  FILETIME = TFileTime;
  PFileTime = ^TFileTime;
}
  TSystemTime = record
    wYear: Word;
    wMonth: Word;
    wDayOfWeek: Word;
    wDay: Word;
    wHour: Word;
    wMinute: Word;
    wSecond: Word;
    wMilliseconds: Word;
  end;
  SYSTEMTIME = TSystemTime;
  PSystemTime = ^TSystemTime;

  TMsg = record
    hwnd: HWND;
    message: UINT;
    wParam: WPARAM;
    lParam: LPARAM;
    time: DWORD;
    pt: TPoint;
  end;
  PMsg = ^TMsg;
  MSG = TMsg;
  tagMSG = TMsg;

  PDispID = ^TDispID; 
  TDispID = LongInt;

  POleStr = PWideChar;
  OleVariant = Variant;
  POleVariant = ^OleVariant;

  { FPC's Windows ActiveX unit names these fields Source/Description
    and types them as WideString. The bindings already use that shape
    under ($IFDEF FPC). }
  TExcepInfo = record
    wCode: Word;
    wReserved: Word;
    Source: WideString;
    Description: WideString;
    HelpFile: WideString;
    dwHelpContext: LongWord;
    pvReserved: Pointer;
    pfnDeferredFillIn: Pointer;
    scode: HRESULT;
  end;

  TDispParams = record
    rgvarg: PVariant;
    rgdispidNamedArgs: PDispID;
    cArgs: LongInt;
    cNamedArgs: LongInt;
  end;
  PDispParams = ^TDispParams;

  IDispatch = interface(IUnknown)
    ['{00020400-0000-0000-C000-000000000046}']
    function GetTypeInfoCount(out Count: Integer): HRESULT; stdcall;
    function GetTypeInfo(Index, LocaleID: Integer; out TypeInfo): HRESULT; stdcall;
    function GetIDsOfNames(const IID: TGUID; Names: Pointer; NameCount, LocaleID: Integer; DispIDs: Pointer): HRESULT; stdcall;
    function Invoke(DispID: Integer; const IID: TGUID; LocaleID: Integer; Flags: Word;
      var Params; VarResult, ExcepInfo, ArgErr: Pointer): HRESULT; stdcall;
  end;

var
  SciterLoadError: string = '';

{$IFDEF UNIX}
function LoadSciterModule(const Dir, FileName: string): HMODULE;
procedure UnloadSciterModule(Module: HMODULE);
function GetProcAddress(Module: HMODULE; ProcName: PAnsiChar): Pointer;
function FreeLibrary(Module: HMODULE): BOOL;
{$ENDIF UNIX}

function StringToOleStr(const S: string): WideString;

function VariantTimeToSystemTime(vtime: Double; var lpSystemTime: TSystemTime): BOOL;
function SystemTimeToVariantTime(const lpSystemTime: TSystemTime; var vtime: Double): BOOL;
function SystemTimeToFileTime(const lpSystemTime: TSystemTime; var lpFileTime: TFileTime): BOOL;
function FileTimeToSystemTime(const lpFileTime: TFileTime; var lpSystemTime: TSystemTime): BOOL;

procedure OutputDebugString(lpOutputString: PChar);
procedure OutputDebugStringA(lpOutputString: PAnsiChar);
procedure OutputDebugStringW(lpOutputString: PWideChar);
function MessageBox(hWnd: HWND; lpText, lpCaption: PChar; uType: UINT): Integer;
function IsWindow(hWnd: HWND): BOOL;

function FileTimeToInt64(const ft: TFileTime): Int64;
procedure Int64ToFileTime(Value: Int64; out ft: TFileTime);

implementation

const
  { 100-ns ticks between 1601-01-01 (FILETIME) and 1970-01-01. }
  UnixFileTimeDelta = Int64(116444736000000000);
  { OLE day 0 (1899-12-30) as a Unix day count. }
  OleUnixDayDelta = 25569.0;
{$IFDEF UNIX}
function dlopen(Name: PAnsiChar; Flags: LongInt): HMODULE; cdecl; external 'dl' name 'dlopen';
function dlsym(Handle: HMODULE; Symbol: PAnsiChar): Pointer; cdecl; external 'dl' name 'dlsym';
function dlclose(Handle: HMODULE): Integer; cdecl; external 'dl' name 'dlclose';
function dlerror: PAnsiChar; cdecl; external 'dl' name 'dlerror';
{$ENDIF UNIX}

function CombinePath(const Dir, Name: string): string;
begin
  if (Dir = '') or (Name = '') then
    Exit(Name);
  if (Dir[Length(Dir)] = '/') or (Dir[Length(Dir)] = '\') then
    Result := Dir + Name
  else
    Result := Dir + '/' + Name;
end;

{$IFDEF UNIX}
function TryDlopen(const Name: string): HMODULE;
var
  Err: PAnsiChar;
begin
  Result := HMODULE(nil);
  if Name = '' then
    Exit;
  Result := dlopen(PAnsiChar(AnsiString(Name)), RTLD_LAZY or RTLD_GLOBAL);
  if Result = HMODULE(nil) then
  begin
    Err := dlerror;
    if Err <> nil then
      SciterLoadError := string(AnsiString(Err))
    else
      SciterLoadError := 'dlopen failed for ' + Name;
  end;
end;

function LoadSciterModule(const Dir, FileName: string): HMODULE;
var
  Tried: string;

  procedure Attempt(const Name: string);
  begin
    if (Result <> HMODULE(nil)) or (Name = '') then
      Exit;
    if Pos('|' + Name + '|', Tried) > 0 then
      Exit;
    Tried := Tried + '|' + Name + '|';
    Result := TryDlopen(Name);
  end;

begin
  Result := HMODULE(nil);
  Tried := '';
  SciterLoadError := '';
  if Dir <> '' then
    Attempt(CombinePath(Dir, FileName));
  Attempt(FileName);
{$IFDEF LINUX}
  Attempt('libsciter-gtk.so');
  Attempt('libsciter.so');
{$ENDIF}
{$IFDEF DARWIN}
  Attempt('libsciter.dylib');
{$ENDIF}
  if Result = HMODULE(nil) then
  begin
    if SciterLoadError = '' then
      SciterLoadError := 'shared library not found';
    SciterLoadError := SciterLoadError + ' (looked for ' + FileName + ')';
  end;
end;

procedure UnloadSciterModule(Module: HMODULE);
begin
  if Module <> HMODULE(nil) then
    dlclose(Module);
end;

function GetProcAddress(Module: HMODULE; ProcName: PAnsiChar): Pointer;
begin
  if (Module = HMODULE(nil)) or (ProcName = nil) then
    Exit(nil);
  Result := dlsym(Module, ProcName);
end;

function FreeLibrary(Module: HMODULE): BOOL;
begin
  UnloadSciterModule(Module);
  Result := True;
end;
{$ENDIF UNIX}

function StringToOleStr(const S: string): WideString;
begin
  Result := WideString(S);
end;

function VariantTimeToSystemTime(vtime: Double; var lpSystemTime: TSystemTime): BOOL;
var
  Y, M, D, H, N, S, MS: Word;
begin
  DecodeDate(vtime, Y, M, D);
  DecodeTime(vtime, H, N, S, MS);
  lpSystemTime.wYear := Y;
  lpSystemTime.wMonth := M;
  lpSystemTime.wDay := D;
  lpSystemTime.wHour := H;
  lpSystemTime.wMinute := N;
  lpSystemTime.wSecond := S;
  lpSystemTime.wMilliseconds := MS;
  lpSystemTime.wDayOfWeek := Word(DayOfWeek(vtime) - 1);
  Result := True;
end;

function SystemTimeToVariantTime(const lpSystemTime: TSystemTime; var vtime: Double): BOOL;
begin
  try
    vtime := EncodeDate(lpSystemTime.wYear, lpSystemTime.wMonth, lpSystemTime.wDay) +
             EncodeTime(lpSystemTime.wHour, lpSystemTime.wMinute, lpSystemTime.wSecond,
                        lpSystemTime.wMilliseconds);
    Result := True;
  except
    vtime := 0;
    Result := False;
  end;
end;

function FileTimeToInt64(const ft: TFileTime): Int64;
begin
  Result := Int64(ft.dwLowDateTime) or (Int64(ft.dwHighDateTime) shl 32);
end;

procedure Int64ToFileTime(Value: Int64; out ft: TFileTime);
begin
  ft.dwLowDateTime := DWORD(Value and $FFFFFFFF);
  ft.dwHighDateTime := DWORD((Value shr 32) and $FFFFFFFF);
end;

function SystemTimeToFileTime(const lpSystemTime: TSystemTime; var lpFileTime: TFileTime): BOOL;
var
  Days: Double;
  Ticks: Int64;
begin
  if not SystemTimeToVariantTime(lpSystemTime, Days) then
    Exit(False);
  Ticks := Round((Days - OleUnixDayDelta) * 86400.0 * 10000000.0) + UnixFileTimeDelta;
  Int64ToFileTime(Ticks, lpFileTime);
  Result := True;
end;

function FileTimeToSystemTime(const lpFileTime: TFileTime; var lpSystemTime: TSystemTime): BOOL;
var
  Ticks: Int64;
  Days: Double;
begin
  Ticks := FileTimeToInt64(lpFileTime) - UnixFileTimeDelta;
  Days := (Ticks / 10000000.0) / 86400.0 + OleUnixDayDelta;
  Result := VariantTimeToSystemTime(Days, lpSystemTime);
end;

procedure OutputDebugString(lpOutputString: PChar);
begin
  if lpOutputString <> nil then
    WriteLn(ErrOutput, string(AnsiString(lpOutputString)));
end;

procedure OutputDebugStringA(lpOutputString: PAnsiChar);
begin
  if lpOutputString <> nil then
    WriteLn(ErrOutput, string(AnsiString(lpOutputString)));
end;

procedure OutputDebugStringW(lpOutputString: PWideChar);
begin
  if lpOutputString <> nil then
    WriteLn(ErrOutput, string(WideString(lpOutputString)));
end;

function MessageBox(hWnd: HWND; lpText, lpCaption: PChar; uType: UINT): Integer;
begin
  if lpCaption <> nil then
    WriteLn(ErrOutput, string(AnsiString(lpCaption)));
  if lpText <> nil then
    WriteLn(ErrOutput, string(AnsiString(lpText)));
  Result := MB_OK;
end;

function IsWindow(hWnd: HWND): BOOL;
begin
  Result := hWnd <> 0;
end;

end.
