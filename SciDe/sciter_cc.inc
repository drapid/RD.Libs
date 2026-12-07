{ Shared compiler setup for the Sciter bindings.
  Windows keeps stdcall (Win32 SCAPI). Everywhere else the C API and
  callbacks use the platform C convention: SCAPI / SC_CALLBACK are empty
  in sciter-x-primitives.h, i.e. cdecl. On x86_64 the two conventions
  match; on i386 Linux they do not, so the keyword itself has to change. }
{$IFDEF FPC}
  {$MODE DELPHI}
  {$H+}
  {$PACKENUM 4}
  {$IFNDEF MSWINDOWS}
    {$PACKRECORDS C}
    {$MACRO ON}
    {$DEFINE stdcall:=cdecl}
  {$ENDIF}
{$ENDIF}
