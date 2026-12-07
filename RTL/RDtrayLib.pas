{
  This file is part of R&Q.
  Under same license

  TtrayIcon — system tray icon wrapper:
    Windows : Shell_NotifyIcon (existing behaviour)
    Linux   : LCL ExtCtrls.TTrayIcon (FPC/Lazarus)
}
unit RDtrayLib;
{$I ..\RDLibsConfig.inc}
{$I NoRTTI.inc}

interface

uses
 {$IFDEF MSWINDOWS}
  Messages,
  Windows,
  ShellApi,
  Classes,
 {$ENDIF MSWINDOWS}
 {$IFDEF FPC}
  {$IFNDEF MSWINDOWS}
  LCLType, // HWND / HICON on Linux
  Controls, ExtCtrls, Classes,
  {$ENDIF}
  LCLIntf,
 {$ENDIF FPC}
  RDGlobal,
 {$IFDEF FMX}
  FMX.Graphics,
 {$ELSE ~FMX}
  Graphics,
 {$ENDIF FMX}
  Types;

{$IFDEF MSWINDOWS}
const
 {$IFDEF FPC}
  NIF_SHOWTIP = $00000080;
  NIIF_USER       = $00000004;
  NIIF_LARGE_ICON = $00000020;
  NIIF_RESPECT_QUIET_TIME = $00000080;
 {$ENDIF FPC}
  WM_TRAY = WM_USER + 1;
  cTRAY_uID = 100;
  flags_v2 = NIF_MESSAGE or NIF_ICON or NIF_TIP;
  flags_v4 = NIF_MESSAGE or NIF_ICON or NIF_TIP or NIF_SHOWTIP;
  flags_info = NIF_INFO or NIF_SHOWTIP or NIF_GUID;

type
  TNotifyIconDataW_V2 = record
    cbSize: DWORD;
    Wnd: HWND;
    uID: UINT;
    uFlags: UINT;
    uCallbackMessage: UINT;
    hIcon: HICON;
    szTip: array [0..127] of WideChar;
    dwState: DWORD;
    dwStateMask: DWORD;
    szInfo: array [0..255] of WideChar;
    case Integer of
      0: (uTimeout: UINT);
      1: (uVersion: UINT;
          szInfoTitle: array [0..63] of WideChar;
          dwInfoFlags: DWORD);
  end;

  TNotifyIconDataW_V4 = record
    cbSize: DWORD;
    Wnd: HWND;
    uID: UINT;
    uFlags: UINT;
    uCallbackMessage: UINT;
    hIcon: HICON;
    szTip: array [0..127] of WideChar;
    dwState: DWORD;
    dwStateMask: DWORD;
    szInfo: array [0..255] of WideChar;
    case Integer of
      0: (uTimeout: UINT);
      1: (uVersion: UINT;
        szInfoTitle: array [0..63] of WideChar;
        dwInfoFlags: DWORD;
        guidItem: TGUID;        // Requires Windows Vista or later
        hBalloonIcon: HICON);   // Requires Windows Vista or later
  end;

  PNotifyIconDataW_V2 = ^TNotifyIconDataW_V2;
  PNotifyIconDataW_V4 = ^TNotifyIconDataW_V4;

const
  NOTIFYIconDataW_V2_SIZE = SizeOf(TNotifyIconDataW_V2);
  NOTIFYIconDataW_V4_SIZE = SizeOf(TNotifyIconDataW_V4);
{$ENDIF MSWINDOWS}

type
  TtrayEvent = (TE_CLICK, TE_2CLICK, TE_RCLICK);

 {$IFDEF Use_Baloons}
  TBalloonIconType = (
    bitNone,    // нет иконки
    bitInfo,    // информационная иконка (синяя)
    bitWarning, // иконка восклицания (жёлтая)
    bitError,  // иконка ошибки (красная)
    bitUser, // кастомная иконка, XP SP2+
    bitNoSound, // без звука, XP+
    bitLargeIcon, // большая иконка, Vista+
    bitRespectQuietTime, // 7+
    bitMask); // Reserved, XP+

  {$IFDEF MSWINDOWS}
const
  aBalloonIconTypes: array [TBalloonIconType] of Byte = (
    NIIF_NONE, NIIF_INFO, NIIF_WARNING, NIIF_ERROR, NIIF_USER,
    NIIF_NOSOUND, NIIF_LARGE_ICON, NIIF_RESPECT_QUIET_TIME, NIIF_ICON_MASK);
  {$ENDIF MSWINDOWS}
 {$ENDIF Use_Baloons}

type
  TTrayEventHandle = procedure(sender: TObject; ev: TtrayEvent) of object;

  TRDTrayicon = class
  private
   {$IFDEF FMX}
    Ico: HICON;
   {$ELSE ~FMX}
    Ico: TIcon;
   {$ENDIF FMX}
    useGUID: Boolean;
    trayIconGuid: TGUID;
    shown, fHidden: Boolean;
   {$IFDEF MSWINDOWS}
    data: TNotifyIconDataW_V4;
    AllocatedHWnd: Boolean;
    procedure wndProc(var Message: TMessage);
   {$IFDEF FPC}
    function getwnd: HWND;
   {$ENDIF FPC}
   {$ELSE !MSWINDOWS}
   {$IFDEF FPC}
    FTray: TObject; // ExtCtrls.TTrayIcon, typed in implementation
    procedure LclClick(Sender: TObject);
    procedure LclDblClick(Sender: TObject);
    procedure LclMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
   {$ENDIF FPC}
   {$ENDIF MSWINDOWS}
    procedure notify(ev: TtrayEvent);
  public
    UsrData: Pointer;
    onEvent: TTrayEventHandle;
    constructor Create(hndl: HWND; pg: PGUID = nil);
    destructor Destroy; override;
    procedure minimize;
    procedure update;
    procedure hide;
    procedure show;
   {$IFDEF Use_Baloons}
    procedure showballoon(const bldelay: Integer;
      const BalloonText, BalloonTitle: String;
      const BalloonIconType: TBalloonIconType);
    procedure hideBalloon;
    function balloon(msg: string; secondsTimeout: real = 3;
      kind: TBalloonIconType = bitNone; title: string = ''): boolean;
   {$ENDIF Use_Baloons}
   {$IFNDEF FMX}
    procedure setIcon(icon: TIcon); overload;
   {$ENDIF ~FMX}
    procedure setIcon(bmp: TBitmap); overload;
    procedure setIcon(icon: HICON); overload;
   {$IFDEF RNQ}
    procedure setIcon(const iName: TPicName); overload;
   {$ENDIF RNQ}
    procedure setTip(const s: String);
    procedure setGUID(const g: TGUID);
    procedure updateHandle(hndl: HWND);
    property Hidden: boolean read fHidden;
  end;

var
  ShowBalloonTime: Int64;
  EnabledBaloons: Boolean;
  TrayIconDataVersion: Integer = 2;

implementation

uses
  SysUtils,
 {$IFDEF FMX}
  FMX.Forms,
  FMX.Helpers.Win,
 {$ELSE ~FMX}
  Forms,
 {$ENDIF FMX}
 {$IFDEF MSWINDOWS}
  RD.Graphics.Utils,
 {$ENDIF MSWINDOWS}
  RDUtils;

{$IFDEF MSWINDOWS}
const
  szClassName = 'TTrayIconClass';
  szAppTitle = 'RD_tray';
  NIF_INFO = $00000010;

var
  msgTaskbarRestart: DWord = DWord(-1);
{$ENDIF MSWINDOWS}

procedure TRDTrayicon.notify(ev: TtrayEvent);
begin
  if Assigned(onEvent) then
    onEvent(Self, ev);
end;

{ ========================= Windows (Shell_NotifyIcon) ========================= }

{$IFDEF MSWINDOWS}

{$IFDEF FPC}
function TrayWndProc(Handle: HWND; iMsg: UINT; WParam_: WPARAM; LParam_: LPARAM): LRESULT; stdcall;
var
  vwsTrayIcon: TRDTrayicon;
begin
  if iMsg = WM_TRAY then
  begin
    vwsTrayIcon := TRDTrayicon(PtrUInt(LCLIntf.GetWindowLong(Handle, GWL_USERDATA)));
    if Assigned(vwsTrayIcon) then
      case LParam_ of
        WM_RBUTTONUP:   vwsTrayIcon.notify(TE_RCLICK);
        WM_LBUTTONUP:   vwsTrayIcon.notify(TE_CLICK);
        WM_LBUTTONDBLCLK: vwsTrayIcon.notify(TE_2CLICK);
      end;
    Result := 1;
    Exit;
  end
  else if iMsg = WM_CREATE then
  begin
    msgTaskbarRestart := RegisterWindowMessage('TaskbarCreated');
    SetWindowLongPtrW(Handle, GWL_USERDATA, PtrInt(PCREATESTRUCT(LParam_)^.lpCreateParams));
  end
  else if iMsg = msgTaskbarRestart then
  begin
    vwsTrayIcon := TRDTrayicon(PtrUInt(LCLIntf.GetWindowLong(Handle, GWL_USERDATA)));
    if Assigned(vwsTrayIcon) then
      vwsTrayIcon.update;
  end;
  Result := DefWindowProc(Handle, iMsg, WParam_, LParam_);
end;

function TRDTrayicon.getwnd: HWND;
var
  Window: Windows.TWNDClassEx;
begin
  if not GetClassInfoEx(hInstance, szClassName, @Window) then
  begin
    Window := Default(Windows.TWNDClassEx);
    Window.cbSize := SizeOf(TWndClassEx);
    Window.style := CS_OWNDC;
    Window.lpfnWndProc := @TrayWndProc;
    Window.cbClsExtra := 0;
    Window.cbWndExtra := 0;
    Window.hInstance := hInstance;
    Window.hCursor := Windows.LoadCursor(0, IDC_ARROW);
    Window.hbrBackground := HBRUSH(GetStockObject(NULL_BRUSH));
    Window.lpszMenuName := nil;
    Window.lpszClassName := szClassName;
    Windows.RegisterClassEx(Window);
  end;

  Result := CreateWindowEx(
        0,            //* Ensure that there will be no button in the bar */
        szClassName,        //* Name of the registered class */
        szAppTitle,         //* Title of the window */
        0,                  //* Style of the window */
        0,                  //* x-position (at beginning) */
        0,                  //* y-position (at beginning) */
        CW_USEDEFAULT,      //* window width */
        CW_USEDEFAULT,      //* window height */
        0,                  //* handle to parent or owner window */
        0,                  //* handle to menu */
        hInstance,          //* handle to application instance */
        Self);               //* pointer to window-creation data */
end;
{$ENDIF FPC}

constructor TRDTrayicon.Create(hndl: HWND; pg: PGUID);
begin
  ZeroMemory(@data, NOTIFYIconDataW_V4_SIZE);
  if TrayIconDataVersion = 4 then
  begin
    if (pg = nil) or IsEqualGUID(pg^, GUID_NULL) then
      useGUID := False;
  end;

  with data do
  begin
    uCallbackMessage := WM_TRAY;
    if TrayIconDataVersion = 4 then
      cbSize := NOTIFYIconDataW_V4_SIZE
    else
      cbSize := NOTIFYIconDataW_V2_SIZE;
   {$IFDEF FPC}
    Wnd := getwnd;
   {$ELSE}
    Wnd := Classes.AllocateHWnd(wndProc);
   {$ENDIF FPC}
    AllocatedHWnd := Wnd <> 0;
    if not AllocatedHWnd then
      Wnd := hndl;
    uID := cTRAY_uID;
    hIcon := 0;
    if TrayIconDataVersion = 4 then
    begin
      uFlags := flags_v4;
      if useGUID then
      begin
        guidItem := trayIconGuid;
        uFlags := flags_v4 or NIF_GUID;
      end;
    end
    else
      uFlags := flags_v2;
  end;

 {$IFDEF FMX}
  Ico := 0;
 {$ELSE}
  Ico := nil;
  setIcon(Application.Icon);
 {$ENDIF}
  setTip(Application.Title);
  shown := False;
  fHidden := True;
end;

destructor TRDTrayicon.Destroy;
begin
  hide;
 {$IFNDEF FPC}
  if AllocatedHWnd then
    Classes.DeallocateHWnd(data.Wnd);
 {$ENDIF}
 {$IFDEF FMX}
  if Ico <> 0 then
    DestroyIcon(Ico);
  Ico := 0;
 {$ELSE}
  FreeAndNil(Ico);
 {$ENDIF}
  inherited;
end;

procedure TRDTrayicon.updateHandle(hndl: HWND);
begin
  if AllocatedHWnd then
    Exit;
  if not shown then
  begin
    data.Wnd := hndl;
    Exit;
  end;
  hide;
  data.Wnd := hndl;
  Shell_NotifyIconW(NIM_ADD, @data);
end;

procedure TRDTrayicon.update;
begin
  if shown and not fHidden then
    if not Shell_NotifyIconW(NIM_MODIFY, @data) then
      Shell_NotifyIconW(NIM_ADD, @data);
end;

 {$IFNDEF FMX}
procedure TRDTrayicon.setIcon(icon: TIcon);
begin
  if icon = nil then
    Exit;
  if Ico = nil then
    Ico := TIcon.Create;
  Ico.Assign(icon);
  data.hIcon := Ico.Handle;
  if TrayIconDataVersion = 4 then
    data.hBalloonIcon := Ico.Handle;
  update;
end;
 {$ENDIF}

procedure TRDTrayicon.setIcon(icon: HICON);
begin
 {$IFDEF FMX}
  if Ico = icon then
    Exit;
  if Ico <> 0 then
    DestroyIcon(Ico);
  Ico := CopyIcon(icon);
  data.hIcon := Ico;
 {$ELSE}
  if Ico = nil then
    Ico := TIcon.Create;
  Ico.Handle := icon;
  data.hIcon := Ico.Handle;
 {$ENDIF}
  if TrayIconDataVersion = 4 then
    data.hBalloonIcon := data.hIcon;
  update;
end;

procedure TRDTrayicon.setIcon(bmp: TBitmap);
begin
 {$IFDEF FMX}
  if Ico <> 0 then
    DestroyIcon(Ico);
  Ico := BitmapToIcon(bmp);
  data.hIcon := Ico;
 {$ELSE}
  if Ico = nil then
    Ico := TIcon.Create;
  Ico.Handle := bmp2ico32(bmp);
  data.hIcon := Ico.Handle;
 {$ENDIF}
  if TrayIconDataVersion = 4 then
    data.hBalloonIcon := data.hIcon;
  update;
end;

 {$IFDEF RNQ}
procedure TRDTrayicon.setIcon(const iName: TPicName);
begin
  if Ico = nil then
    Ico := TIcon.Create;
  if theme.pic2ico(RQteTrayNotify, iName, Ico) then
  begin
    data.hIcon := Ico.Handle;
    if TrayIconDataVersion = 4 then
      data.hBalloonIcon := Ico.Handle;
  end
  else
  begin
    Ico.Handle := 0;
    data.hIcon := 0;
    data.hBalloonIcon := 0;
  end;
  update;
end;
 {$ENDIF RNQ}

procedure TRDTrayicon.setTip(const s: String);
var
  ws: WideString;
begin
  ZeroMemory(@data.szTip[0], SizeOf(data.szTip));
  ws := s;
  StrLCopy(data.szTip, PWideChar(ws), Length(ws));
  update;
end;

procedure TRDTrayicon.setGUID(const g: TGUID);
begin
  if IsEqualGUID(g, GUID_NULL) then
    useGUID := False
  else
  begin
    useGUID := True;
    data.guidItem := g;
    trayIconGuid := g;
  end;
  update;
end;

procedure TRDTrayicon.minimize;
begin
  show;
end;

procedure TRDTrayicon.show;
begin
  shown := True;
  fHidden := False;
  Shell_NotifyIconW(NIM_ADD, @data);
end;

procedure TRDTrayicon.hide;
begin
  fHidden := True;
  if shown then
    Shell_NotifyIconW(NIM_DELETE, @data);
end;

 {$IFDEF Use_Baloons}
function TRDTrayicon.balloon(msg: string; secondsTimeout: real;
  kind: TBalloonIconType; title: string): boolean;
begin
  data.dwInfoFlags := aBalloonIconTypes[kind];
  StrLCopy(PWideChar(@data.szInfo[0]), PWideChar(msg), SizeOf(data.szInfo) div SizeOf(WideChar) - 1);
  StrLCopy(PWideChar(@data.szInfoTitle[0]), PWideChar(title), SizeOf(data.szInfoTitle) div SizeOf(WideChar) - 1);
  data.uVersion := Round(secondsTimeout * 1000);
  data.uFlags := data.uFlags or NIF_INFO;
  update;
  data.uFlags := data.uFlags and not NIF_INFO;
  Result := True;
end;

procedure TRDTrayicon.showballoon(const bldelay: integer;
  const BalloonText, BalloonTitle: String;
  const BalloonIconType: TBalloonIconType);
var
  NID_50: TNotifyIconDataW_V4;
  t: String;
begin
  if not EnabledBaloons then
    Exit;
  if BalloonText = '' then
    t := '_'
  else
    t := BalloonText;
  ShowBalloonTime := bldelay;
  ZeroMemory(@NID_50, NOTIFYIconDataW_V4_SIZE);
  with NID_50 do
  begin
    if TrayIconDataVersion = 4 then
      cbSize := NOTIFYIconDataW_V4_SIZE
    else
      cbSize := NOTIFYIconDataW_V2_SIZE;
    Wnd := data.Wnd;
    uID := data.uID;
    uFlags := NIF_INFO;
    StrLCopy(PWideChar(@szInfo[0]), PWideChar(t), 255);
    uTimeout := 30000;
    StrLCopy(PWideChar(@szInfoTitle[0]), PWideChar(BalloonTitle), 63);
    dwInfoFlags := aBalloonIconTypes[BalloonIconType];
    guidItem := data.guidItem;
  end;
  Shell_NotifyIconW(NIM_MODIFY, @NID_50);
end;

procedure TRDTrayicon.hideBalloon;
var
  NID_50: TNotifyIconDataW_V2;
begin
  ShowBalloonTime := 0;
  if not EnabledBaloons then
    Exit;
  ZeroMemory(@NID_50, NOTIFYIconDataW_V2_SIZE);
  with NID_50 do
  begin
    cbSize := NOTIFYIconDataW_V2_SIZE;
    Wnd := data.Wnd;
    uID := data.uID;
    uFlags := NIF_INFO;
  end;
  Shell_NotifyIconW(NIM_MODIFY, @NID_50);
end;
 {$ENDIF Use_Baloons}

procedure TRDTrayicon.wndProc(var Message: TMessage);
begin
  case Message.Msg of
    WM_TRAY:
      case Message.LParam of
        WM_RBUTTONUP:   notify(TE_RCLICK);
        WM_LBUTTONUP:   notify(TE_CLICK);
        WM_LBUTTONDBLCLK: notify(TE_2CLICK);
      end;
    WM_QUERYENDSESSION:
      Message.Result := 1;
    WM_ENDSESSION:
      if TWmEndSession(Message).EndSession then
        hide;
  else
   {$IFNDEF FPC}
    Message.Result := DefWindowProc(data.Wnd, Message.Msg, Message.WParam, Message.LParam);
   {$ENDIF}
  end;
end;

{$ENDIF MSWINDOWS}

{ ========================= Linux / non-Windows (LCL TTrayIcon) ========================= }

{$IFNDEF MSWINDOWS}

{$IFDEF FPC}

type
  TLclTray = ExtCtrls.TTrayIcon;

constructor TRDTrayicon.Create(hndl: HWND; pg: PGUID);
var
  t: TLclTray;
begin
  inherited Create;
  shown := False;
  fHidden := True;
  useGUID := False;
  if (pg <> nil) and not IsEqualGUID(pg^, GUID_NULL) then
  begin
    useGUID := True;
    trayIconGuid := pg^;
  end;

  Ico := nil;
  t := TLclTray.Create(nil);
  t.OnClick := LclClick;
  //t.OnClick := {$IFDEF FPC}@{$ENDIF}LclClick;
  t.OnDblClick := LclDblClick;
  t.OnMouseUp := LclMouseUp;
  FTray := t;

  try
    if Assigned(Application.Icon) and (Application.Icon.Handle <> 0) then
      setIcon(Application.Icon);
  except
  end;
  setTip(Application.Title);
end;

destructor TRDTrayicon.Destroy;
begin
  hide;
  FreeAndNil(FTray);
  FreeAndNil(Ico);
  inherited;
end;

procedure TRDTrayicon.LclClick(Sender: TObject);
begin
  notify(TE_CLICK);
end;

procedure TRDTrayicon.LclDblClick(Sender: TObject);
begin
  notify(TE_2CLICK);
end;

procedure TRDTrayicon.LclMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbRight then
    notify(TE_RCLICK);
end;

procedure TRDTrayicon.updateHandle(hndl: HWND);
begin
  // LCL tray does not bind to a parent HWND
end;

procedure TRDTrayicon.update;
begin
  // LCL applies property changes immediately
end;

procedure TRDTrayicon.setIcon(icon: TIcon);
var
  t: TLclTray;
begin
  if icon = nil then
    Exit;
  if Ico = nil then
    Ico := TIcon.Create;
  Ico.Assign(icon);
  t := TLclTray(FTray);
  if Assigned(t) then
  begin
    t.Icon.Assign(Ico);
    if shown and not fHidden then
      t.Visible := True;
  end;
end;

procedure TRDTrayicon.setIcon(icon: HICON);
var
  t: TLclTray;
begin
  if Ico = nil then
    Ico := TIcon.Create;
  if icon <> 0 then
    Ico.Handle := icon
  else
    Ico.Handle := 0;
  t := TLclTray(FTray);
  if Assigned(t) then
  begin
    t.Icon.Assign(Ico);
    if shown and not fHidden then
      t.Visible := True;
  end;
end;

procedure TRDTrayicon.setIcon(bmp: TBitmap);
var
  t: TLclTray;
begin
  if bmp = nil then
    Exit;
  if Ico = nil then
    Ico := TIcon.Create;
  // LCL: assign bitmap into icon (platform icon handle created by widgetset)
  try
    Ico.Assign(bmp);
  except
    // fallback: draw onto icon via picture if Assign fails
    try
      Ico.SetSize(bmp.Width, bmp.Height);
      Ico.Canvas.Draw(0, 0, bmp);
    except
    end;
  end;
  t := TLclTray(FTray);
  if Assigned(t) then
  begin
    t.Icon.Assign(Ico);
    if shown and not fHidden then
      t.Visible := True;
  end;
end;

 {$IFDEF RNQ}
procedure TRDTrayicon.setIcon(const iName: TPicName);
begin
  if Ico = nil then
    Ico := TIcon.Create;
  if theme.pic2ico(RQteTrayNotify, iName, Ico) then
    setIcon(Ico)
  else
  begin
    Ico.Handle := 0;
    setIcon(Ico);
  end;
end;
 {$ENDIF RNQ}

procedure TRDTrayicon.setTip(const s: String);
var
  t: TLclTray;
begin
  t := TLclTray(FTray);
  if Assigned(t) then
    t.Hint := s;
end;

procedure TRDTrayicon.setGUID(const g: TGUID);
begin
  // GUIDs are a Windows tray feature; keep for API compatibility
  if IsEqualGUID(g, GUID_NULL) then
    useGUID := False
  else
  begin
    useGUID := True;
    trayIconGuid := g;
  end;
end;

procedure TRDTrayicon.minimize;
begin
  show;
end;

procedure TRDTrayicon.show;
var
  t: TLclTray;
begin
  shown := True;
  fHidden := False;
  t := TLclTray(FTray);
  if Assigned(t) then
    t.Visible := True;
end;

procedure TRDTrayicon.hide;
var
  t: TLclTray;
begin
  fHidden := True;
  t := TLclTray(FTray);
  if Assigned(t) then
    t.Visible := False;
end;

 {$IFDEF Use_Baloons}
function TRDTrayicon.balloon(msg: string; secondsTimeout: real;
  kind: TBalloonIconType; title: string): boolean;
var
  t: TLclTray;
begin
  Result := False;
  t := TLclTray(FTray);
  if not Assigned(t) then
    Exit;
  t.BalloonTitle := title;
  t.BalloonHint := msg;
  case kind of
    bitInfo:    t.BalloonFlags := bfInfo;
    bitWarning: t.BalloonFlags := bfWarning;
    bitError:   t.BalloonFlags := bfError;
  else
    t.BalloonFlags := bfNone;
  end;
  t.ShowBalloonHint;
  Result := True;
end;

procedure TRDTrayicon.showballoon(const bldelay: integer;
  const BalloonText, BalloonTitle: String;
  const BalloonIconType: TBalloonIconType);
begin
  if not EnabledBaloons then
    Exit;
  ShowBalloonTime := bldelay;
  balloon(BalloonText, 3, BalloonIconType, BalloonTitle);
end;

procedure TRDTrayicon.hideBalloon;
begin
  // LCL has no explicit hide; balloon auto-dismisses
  ShowBalloonTime := 0;
end;
 {$ENDIF Use_Baloons}

{$ELSE ~FPC}

{ Non-Windows non-FPC: stubs so the unit still compiles }

constructor TRDTrayicon.Create(hndl: HWND; pg: PGUID);
begin
  inherited Create;
  shown := False;
  fHidden := True;
  Ico := nil;
end;

destructor TRDTrayicon.Destroy;
begin
  FreeAndNil(Ico);
  inherited;
end;

procedure TRDTrayicon.updateHandle(hndl: HWND); begin end;
procedure TRDTrayicon.update; begin end;
procedure TRDTrayicon.setIcon(icon: TIcon); begin end;
procedure TRDTrayicon.setIcon(icon: HICON); begin end;
procedure TRDTrayicon.setIcon(bmp: TBitmap); begin end;
 {$IFDEF RNQ}
procedure TRDTrayicon.setIcon(const iName: TPicName); begin end;
 {$ENDIF}
procedure TRDTrayicon.setTip(const s: String); begin end;
procedure TRDTrayicon.setGUID(const g: TGUID); begin end;
procedure TRDTrayicon.minimize; begin end;
procedure TRDTrayicon.show; begin shown := True; fHidden := False; end;
procedure TRDTrayicon.hide; begin fHidden := True; end;
 {$IFDEF Use_Baloons}
function TRDTrayicon.balloon(msg: string; secondsTimeout: real;
  kind: TBalloonIconType; title: string): boolean; begin Result := False; end;
procedure TRDTrayicon.showballoon(const bldelay: integer;
  const BalloonText, BalloonTitle: String;
  const BalloonIconType: TBalloonIconType); begin end;
procedure TRDTrayicon.hideBalloon; begin end;
 {$ENDIF}

{$ENDIF FPC}

{$ENDIF MSWINDOWS}

end.
