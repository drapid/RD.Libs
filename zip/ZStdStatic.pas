unit ZStdStatic;

{ build 4: externals live in interface, $L at the top of implementation }

(*
 * Static-link version of ZSTDLib for Delphi / Free Pascal (Win64).
 *
 * Based on the dynamic ZSTDLib.pas (Yann Collet / Facebook Zstandard bindings).
 * Object files extracted from libzstd_static.lib (MSVC COFF x64).
 *
 * Usage:
 *   1. Add this unit to your project.
 *   2. Keep all *.o files from this folder next to the unit (or adjust {$L} paths).
 *   3. Target platform: Win64.
 *
 * Notes:
 *   - Symbols are undecorated cdecl (MSVC x64 style) — matches declarations below.
 *   - MSVC objects expect the C runtime (memset/memcpy/malloc/...). Those
 *     symbols are implemented in this unit. Delphi also drops an .o unless
 *     Pascal code references at least one of its symbols; initialization
 *     pins one anchor per object.
 *   - This static lib was built single-threaded. ZSTD_c_nbWorkers is not
 *     wired (zstdmt/pool objects are not linked and not referenced).
 *   - This unit does NOT support the experimental API that requires
 *     ZSTD_STATIC_LINKING_ONLY in the C header.
 *)

{$IFDEF FPC}
  {$MODE DELPHI}
  {$PACKRECORDS C}
{$ENDIF}

// Native ARM64 static lib (machine 0xAA64). ARM64EC is a different ABI and
// cannot link this file. dccarm64ec also rejects {$L}.
{$IF defined(ARM64EC)}
  {$MESSAGE ERROR 'ZStdStatic: libzstd_static_arm64.lib is native ARM64, not ARM64EC. Rebuild zstd with /arm64EC, or use libzstd.dll.'}
{$ELSEIF defined(CPUARM64)}
  {$DEFINE ZSTD_ARM64_LIB}
{$ELSEIF defined(CPUX64) or defined(WIN64)}
  {$DEFINE ZSTD_X64_OBJS}
{$IFEND}

interface

uses
 {$IFDEF MSWINDOWS}
  Windows,
 {$ENDIF MSWINDOWS}
 {$IFDEF FPC}
  mormot.lib.static,
 {$ENDIF FPC}
  SysUtils;

{$Z4}

type
  unsigned = DWORD;
  int      = Integer;

{$IFDEF FPC}
type
  ssize_t = IntPtr;
  size_t  = NativeUInt;   // better for 64-bit
{$ELSE}
type
  size_t  = NativeUInt;
{$ENDIF}

type
  EZSTDException = class(Exception)
  public
    constructor Create(const AFunctionName: string; ACode: size_t);
  private
    FCode: size_t;
  end;

procedure ZSTDError(const AFunctionName: string; ACode: size_t);
function  ZSTDCheck(const AFunctionName: string; ACode: size_t): size_t;

{ Version }
function ZSTD_versionNumber: unsigned; cdecl;
{$IFDEF ZSTD_X64_OBJS} external; {$ENDIF}
{$IFDEF ZSTD_ARM64_LIB} external 'libzstd_static_arm64.lib'; {$ENDIF}
function ZSTD_versionString: PAnsiChar; cdecl;
{$IFDEF ZSTD_X64_OBJS} external; {$ENDIF}
{$IFDEF ZSTD_ARM64_LIB} external 'libzstd_static_arm64.lib'; {$ENDIF}

const
  ZSTD_CLEVEL_DEFAULT = 3;

  ZSTD_MAGICNUMBER           = $FD2FB528;
  ZSTD_MAGIC_DICTIONARY      = $EC30A437;
  ZSTD_MAGIC_SKIPPABLE_START = $184D2A50;
  ZSTD_MAGIC_SKIPPABLE_MASK  = $FFFFFFF0;

  ZSTD_BLOCKSIZELOG_MAX = 17;
  ZSTD_BLOCKSIZE_MAX    = (1 shl ZSTD_BLOCKSIZELOG_MAX);

  ZSTD_CONTENTSIZE_UNKNOWN = Int64(-1);
  ZSTD_CONTENTSIZE_ERROR   = Int64(-2);

{ Simple API }
function ZSTD_compress(dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t; compressionLevel: int): size_t; cdecl; external;

function ZSTD_decompress(dst: Pointer; dstCapacity: size_t;
  src: Pointer; compressedSize: size_t): size_t; cdecl; external;

function ZSTD_getFrameContentSize(src: Pointer; srcSize: size_t): Int64; cdecl; external;
function ZSTD_getDecompressedSize(src: Pointer; srcSize: size_t): Int64; cdecl; external;
function ZSTD_findFrameCompressedSize(src: Pointer; srcSize: size_t): size_t; cdecl; external;

function ZSTD_compressBound(srcSize: size_t): size_t; cdecl; external;
function ZSTD_isError(code: size_t): unsigned; cdecl; external;
function ZSTD_getErrorName(code: size_t): PAnsiChar; cdecl; external;
function ZSTD_minCLevel: int; cdecl; external;
function ZSTD_maxCLevel: int; cdecl; external;

{ Explicit context }
type
  ZSTD_CCtx = type Pointer;
  ZSTD_DCtx = type Pointer;

function ZSTD_createCCtx: ZSTD_CCtx; cdecl; external;
function ZSTD_freeCCtx(cctx: ZSTD_CCtx): size_t; cdecl; external;
function ZSTD_compressCCtx(ctx: ZSTD_CCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t; compressionLevel: int): size_t; cdecl; external;

function ZSTD_createDCtx: ZSTD_DCtx; cdecl; external;
function ZSTD_freeDCtx(dctx: ZSTD_DCtx): size_t; cdecl; external;
function ZSTD_decompressDCtx(dctx: ZSTD_DCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t): size_t; cdecl; external;

{ Advanced compression API }
type
  ZSTD_strategy = (
    ZSTD_fast     = 1,
    ZSTD_dfast    = 2,
    ZSTD_greedy   = 3,
    ZSTD_lazy     = 4,
    ZSTD_lazy2    = 5,
    ZSTD_btlazy2  = 6,
    ZSTD_btopt    = 7,
    ZSTD_btultra  = 8,
    ZSTD_btultra2 = 9
  );

  ZSTD_cParameter = (
    ZSTD_c_compressionLevel          = 100,
    ZSTD_c_windowLog                 = 101,
    ZSTD_c_hashLog                   = 102,
    ZSTD_c_chainLog                  = 103,
    ZSTD_c_searchLog                 = 104,
    ZSTD_c_minMatch                  = 105,
    ZSTD_c_targetLength              = 106,
    ZSTD_c_strategy                  = 107,

    ZSTD_c_enableLongDistanceMatching = 160,
    ZSTD_c_ldmHashLog                = 161,
    ZSTD_c_ldmMinMatch               = 162,
    ZSTD_c_ldmBucketSizeLog          = 163,
    ZSTD_c_ldmHashRateLog            = 164,

    ZSTD_c_contentSizeFlag           = 200,
    ZSTD_c_checksumFlag              = 201,
    ZSTD_c_dictIDFlag                = 202,

    ZSTD_c_nbWorkers                 = 400,
    ZSTD_c_jobSize                   = 401,
    ZSTD_c_overlapLog                = 402,

    ZSTD_c_experimentalParam1        = 500,
    ZSTD_c_experimentalParam2        = 10,
    ZSTD_c_experimentalParam3        = 1000,
    ZSTD_c_experimentalParam4        = 1001,
    ZSTD_c_experimentalParam5        = 1002,
    ZSTD_c_experimentalParam6        = 1003
  );

  ZSTD_bounds = record
    error: size_t;
    lowerBound: int;
    upperBound: int;
  end;

function ZSTD_cParam_getBounds(cParam: ZSTD_cParameter): ZSTD_bounds; cdecl; external;
function ZSTD_CCtx_setParameter(cctx: ZSTD_CCtx; param: ZSTD_cParameter; value: int): size_t; cdecl; external;
function ZSTD_CCtx_setPledgedSrcSize(cctx: ZSTD_CCtx; pledgedSrcSize: Int64): size_t; cdecl; external;

type
  ZSTD_ResetDirective = (
    ZSTD_reset_session_only           = 1,
    ZSTD_reset_parameters             = 2,
    ZSTD_reset_session_and_parameters = 3
  );

function ZSTD_CCtx_reset(cctx: ZSTD_CCtx; reset: ZSTD_ResetDirective): size_t; cdecl; external;
function ZSTD_compress2(cctx: ZSTD_CCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t): size_t; cdecl; external;

{ Advanced decompression API }
type
  ZSTD_dParameter = (
    ZSTD_d_windowLogMax     = 100,
    ZSTD_d_experimentalParam1 = 1000
  );

function ZSTD_dParam_getBounds(dParam: ZSTD_dParameter): ZSTD_bounds; cdecl; external;
function ZSTD_DCtx_setParameter(dctx: ZSTD_DCtx; param: ZSTD_dParameter; value: int): size_t; cdecl; external;
function ZSTD_DCtx_reset(dctx: ZSTD_DCtx; reset: ZSTD_ResetDirective): size_t; cdecl; external;

{ Streaming }
type
  ZSTD_inBuffer = record
    src:  Pointer;
    size: size_t;
    pos:  size_t;
  end;

  ZSTD_outBuffer = record
    dst:  Pointer;
    size: size_t;
    pos:  size_t;
  end;

  ZSTD_CStream = type ZSTD_CCtx;
  ZSTD_DStream = type ZSTD_DCtx;

  ZSTD_EndDirective = (
    ZSTD_e_continue = 0,
    ZSTD_e_flush    = 1,
    ZSTD_e_end      = 2
  );

function ZSTD_createCStream: ZSTD_CStream; cdecl; external;
function ZSTD_freeCStream(zcs: ZSTD_CStream): size_t; cdecl; external;
function ZSTD_compressStream2(cctx: ZSTD_CCtx; var output: ZSTD_outBuffer;
  var input: ZSTD_inBuffer; endOp: ZSTD_EndDirective): size_t; cdecl; external;

function ZSTD_CStreamInSize: size_t; cdecl; external;
function ZSTD_CStreamOutSize: size_t; cdecl; external;

function ZSTD_initCStream(zcs: ZSTD_CStream; compressionLevel: int): size_t; cdecl; external;
function ZSTD_compressStream(zcs: ZSTD_CStream; var output: ZSTD_outBuffer;
  var input: ZSTD_inBuffer): size_t; cdecl; external;
function ZSTD_flushStream(zcs: ZSTD_CStream; var output: ZSTD_outBuffer): size_t; cdecl; external;
function ZSTD_endStream(zcs: ZSTD_CStream; var output: ZSTD_outBuffer): size_t; cdecl; external;

function ZSTD_createDStream: ZSTD_DStream; cdecl; external;
function ZSTD_freeDStream(zds: ZSTD_DStream): size_t; cdecl; external;
function ZSTD_initDStream(zds: ZSTD_DStream): size_t; cdecl; external;
function ZSTD_decompressStream(zds: ZSTD_DStream; var output: ZSTD_outBuffer;
  var input: ZSTD_inBuffer): size_t; cdecl; external;
function ZSTD_DStreamInSize: size_t; cdecl; external;
function ZSTD_DStreamOutSize: size_t; cdecl; external;

{ Dictionary API }
function ZSTD_compress_usingDict(ctx: ZSTD_CCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t; dict: Pointer; dictSize: size_t;
  compressionLevel: int): size_t; cdecl; external;

function ZSTD_decompress_usingDict(dctx: ZSTD_DCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t; dict: Pointer; dictSize: size_t): size_t; cdecl; external;

type
  ZSTD_CDict = type Pointer;
  ZSTD_DDict = type Pointer;

function ZSTD_createCDict(dictBuffer: Pointer; dictSize: size_t;
  compressionLevel: int): ZSTD_CDict; cdecl; external;
function ZSTD_freeCDict(CDict: ZSTD_CDict): size_t; cdecl; external;
function ZSTD_compress_usingCDict(cctx: ZSTD_CCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t; cdict: ZSTD_CDict): size_t; cdecl; external;

function ZSTD_createDDict(dictBuffer: Pointer; dictSize: size_t): ZSTD_DDict; cdecl; external;
function ZSTD_freeDDict(ddict: ZSTD_DDict): size_t; cdecl; external;
function ZSTD_decompress_usingDDict(dctx: ZSTD_DCtx; dst: Pointer; dstCapacity: size_t;
  src: Pointer; srcSize: size_t; ddict: ZSTD_DDict): size_t; cdecl; external;

function ZSTD_getDictID_fromDict(dict: Pointer; dictSize: size_t): unsigned; cdecl; external;
function ZSTD_getDictID_fromDDict(ddict: ZSTD_DDict): unsigned; cdecl; external;
function ZSTD_getDictID_fromFrame(src: Pointer; srcSize: size_t): unsigned; cdecl; external;

function ZSTD_CCtx_loadDictionary(cctx: ZSTD_CCtx; dict: Pointer; dictSize: size_t): size_t; cdecl; external;
function ZSTD_CCtx_refCDict(cctx: ZSTD_CCtx; cdict: ZSTD_CDict): size_t; cdecl; external;
function ZSTD_CCtx_refPrefix(cctx: ZSTD_CCtx; prefix: Pointer; prefixSize: size_t): size_t; cdecl; external;

function ZSTD_DCtx_loadDictionary(dctx: ZSTD_DCtx; dict: Pointer; dictSize: size_t): size_t; cdecl; external;
function ZSTD_DCtx_refDDict(dctx: ZSTD_DCtx; ddict: ZSTD_DDict): size_t; cdecl; external;
function ZSTD_DCtx_refPrefix(dctx: ZSTD_DCtx; prefix: Pointer; prefixSize: size_t): size_t; cdecl; external;

{ Memory management helpers }
function ZSTD_sizeof_CCtx(cctx: ZSTD_CCtx): size_t; cdecl; external;
function ZSTD_sizeof_DCtx(dctx: ZSTD_DCtx): size_t; cdecl; external;
function ZSTD_sizeof_CStream(zcs: ZSTD_CStream): size_t; cdecl; external;
function ZSTD_sizeof_DStream(zds: ZSTD_DStream): size_t; cdecl; external;
function ZSTD_sizeof_CDict(cdict: ZSTD_CDict): size_t; cdecl; external;
function ZSTD_sizeof_DDict(ddict: ZSTD_DDict): size_t; cdecl; external;

const
  sZSTD_versionNumber                       = 'ZSTD_versionNumber';
  sZSTD_versionString                       = 'ZSTD_versionString';
  sZSTD_compress                            = 'ZSTD_compress';
  sZSTD_decompress                          = 'ZSTD_decompress';
  sZSTD_getFrameContentSize                 = 'ZSTD_getFrameContentSize';
  sZSTD_getDecompressedSize                 = 'ZSTD_getDecompressedSize';
  sZSTD_findFrameCompressedSize             = 'ZSTD_findFrameCompressedSize';
  sZSTD_compressBound                       = 'ZSTD_compressBound';
  sZSTD_isError                             = 'ZSTD_isError';
  sZSTD_getErrorName                        = 'ZSTD_getErrorName';
  sZSTD_minCLevel                           = 'ZSTD_minCLevel';
  sZSTD_maxCLevel                           = 'ZSTD_maxCLevel';
  sZSTD_createCCtx                          = 'ZSTD_createCCtx';
  sZSTD_freeCCtx                            = 'ZSTD_freeCCtx';
  sZSTD_compressCCtx                        = 'ZSTD_compressCCtx';
  sZSTD_createDCtx                          = 'ZSTD_createDCtx';
  sZSTD_freeDCtx                            = 'ZSTD_freeDCtx';
  sZSTD_decompressDCtx                      = 'ZSTD_decompressDCtx';
  sZSTD_cParam_getBounds                    = 'ZSTD_cParam_getBounds';
  sZSTD_CCtx_setParameter                   = 'ZSTD_CCtx_setParameter';
  sZSTD_CCtx_setPledgedSrcSize              = 'ZSTD_CCtx_setPledgedSrcSize';
  sZSTD_CCtx_reset                          = 'ZSTD_CCtx_reset';
  sZSTD_compress2                           = 'ZSTD_compress2';
  sZSTD_dParam_getBounds                    = 'ZSTD_dParam_getBounds';
  sZSTD_DCtx_setParameter                   = 'ZSTD_DCtx_setParameter';
  sZSTD_DCtx_reset                          = 'ZSTD_DCtx_reset';
  sZSTD_createCStream                       = 'ZSTD_createCStream';
  sZSTD_freeCStream                         = 'ZSTD_freeCStream';
  sZSTD_compressStream2                     = 'ZSTD_compressStream2';
  sZSTD_CStreamInSize                       = 'ZSTD_CStreamInSize';
  sZSTD_CStreamOutSize                      = 'ZSTD_CStreamOutSize';
  sZSTD_initCStream                         = 'ZSTD_initCStream';
  sZSTD_compressStream                      = 'ZSTD_compressStream';
  sZSTD_flushStream                         = 'ZSTD_flushStream';
  sZSTD_endStream                           = 'ZSTD_endStream';
  sZSTD_createDStream                       = 'ZSTD_createDStream';
  sZSTD_freeDStream                         = 'ZSTD_freeDStream';
  sZSTD_initDStream                         = 'ZSTD_initDStream';
  sZSTD_decompressStream                    = 'ZSTD_decompressStream';
  sZSTD_DStreamInSize                       = 'ZSTD_DStreamInSize';
  sZSTD_DStreamOutSize                      = 'ZSTD_DStreamOutSize';
  sZSTD_compress_usingDict                  = 'ZSTD_compress_usingDict';
  sZSTD_decompress_usingDict                = 'ZSTD_decompress_usingDict';
  sZSTD_createCDict                         = 'ZSTD_createCDict';
  sZSTD_freeCDict                           = 'ZSTD_freeCDict';
  sZSTD_compress_usingCDict                 = 'ZSTD_compress_usingCDict';
  sZSTD_createDDict                         = 'ZSTD_createDDict';
  sZSTD_freeDDict                           = 'ZSTD_freeDDict';
  sZSTD_decompress_usingDDict               = 'ZSTD_decompress_usingDDict';
  sZSTD_getDictID_fromDict                  = 'ZSTD_getDictID_fromDict';
  sZSTD_getDictID_fromDDict                 = 'ZSTD_getDictID_fromDDict';
  sZSTD_getDictID_fromFrame                 = 'ZSTD_getDictID_fromFrame';
  sZSTD_CCtx_loadDictionary                 = 'ZSTD_CCtx_loadDictionary';
  sZSTD_CCtx_refCDict                       = 'ZSTD_CCtx_refCDict';
  sZSTD_CCtx_refPrefix                      = 'ZSTD_CCtx_refPrefix';
  sZSTD_DCtx_loadDictionary                 = 'ZSTD_DCtx_loadDictionary';
  sZSTD_DCtx_refDDict                       = 'ZSTD_DCtx_refDDict';
  sZSTD_DCtx_refPrefix                      = 'ZSTD_DCtx_refPrefix';
  sZSTD_sizeof_CCtx                         = 'ZSTD_sizeof_CCtx';
  sZSTD_sizeof_DCtx                         = 'ZSTD_sizeof_DCtx';
  sZSTD_sizeof_CStream                      = 'ZSTD_sizeof_CStream';
  sZSTD_sizeof_DStream                      = 'ZSTD_sizeof_DStream';
  sZSTD_sizeof_CDict                        = 'ZSTD_sizeof_CDict';
  sZSTD_sizeof_DDict                        = 'ZSTD_sizeof_DDict';

 {$IFDEF FPC}
  {$LINKLIB libmsvcrt.a}
 {$ENDIF FPC}

{ Internal symbols. dcc64 only resolves a COFF name that is declared here. }
procedure FSE_getErrorName; cdecl; external;
procedure FSE_isError; cdecl; external;
procedure FSE_readNCount; cdecl; external;
procedure FSE_readNCount_bmi2; cdecl; external;
procedure FSE_versionNumber; cdecl; external;
procedure HUF_getErrorName; cdecl; external;
procedure HUF_isError; cdecl; external;
procedure HUF_readStats; cdecl; external;
procedure HUF_readStats_wksp; cdecl; external;
procedure ERR_getErrorString; cdecl; external;
procedure FSE_NCountWriteBound; cdecl; external;
procedure FSE_buildCTable_rle; cdecl; external;
procedure FSE_buildCTable_wksp; cdecl; external;
procedure FSE_compressBound; cdecl; external;
procedure FSE_compress_usingCTable; cdecl; external;
procedure FSE_normalizeCount; cdecl; external;
procedure FSE_optimalTableLog; cdecl; external;
procedure FSE_optimalTableLog_internal; cdecl; external;
procedure FSE_writeNCount; cdecl; external;
procedure FSE_buildDTable_wksp; cdecl; external;
procedure FSE_decompress_wksp_bmi2; cdecl; external;
procedure HIST_add; cdecl; external;
procedure HIST_count; cdecl; external;
procedure HIST_countFast; cdecl; external;
procedure HIST_countFast_wksp; cdecl; external;
procedure HIST_count_simple; cdecl; external;
procedure HIST_count_wksp; cdecl; external;
procedure HIST_isError; cdecl; external;
procedure HUF_buildCTable_wksp; cdecl; external;
procedure HUF_cardinality; cdecl; external;
procedure HUF_compress1X_repeat; cdecl; external;
procedure HUF_compress1X_usingCTable; cdecl; external;
procedure HUF_compress4X_repeat; cdecl; external;
procedure HUF_compress4X_usingCTable; cdecl; external;
procedure HUF_compressBound; cdecl; external;
procedure HUF_estimateCompressedSize; cdecl; external;
procedure HUF_getNbBitsFromCTable; cdecl; external;
procedure HUF_minTableLog; cdecl; external;
procedure HUF_optimalTableLog; cdecl; external;
procedure HUF_readCTable; cdecl; external;
procedure HUF_readCTableHeader; cdecl; external;
procedure HUF_validateCTable; cdecl; external;
procedure HUF_writeCTable_wksp; cdecl; external;
procedure HUF_decompress1X1_DCtx_wksp; cdecl; external;
procedure HUF_decompress1X2_DCtx_wksp; cdecl; external;
procedure HUF_decompress1X_DCtx_wksp; cdecl; external;
procedure HUF_decompress1X_usingDTable; cdecl; external;
procedure HUF_decompress4X_hufOnly_wksp; cdecl; external;
procedure HUF_decompress4X_usingDTable; cdecl; external;
procedure HUF_readDTableX1_wksp; cdecl; external;
procedure HUF_readDTableX2_wksp; cdecl; external;
procedure HUF_selectDecoder; cdecl; external;
procedure HUF_decompress4X1_usingDTable_internal_fast_asm_loop; cdecl; external;
procedure HUF_decompress4X2_usingDTable_internal_fast_asm_loop; cdecl; external;
procedure _HUF_decompress4X1_usingDTable_internal_fast_asm_loop; cdecl; external;
procedure _HUF_decompress4X2_usingDTable_internal_fast_asm_loop; cdecl; external;
procedure ZSTD_XXH32; cdecl; external;
procedure ZSTD_XXH32_canonicalFromHash; cdecl; external;
procedure ZSTD_XXH32_copyState; cdecl; external;
procedure ZSTD_XXH32_createState; cdecl; external;
procedure ZSTD_XXH32_digest; cdecl; external;
procedure ZSTD_XXH32_freeState; cdecl; external;
procedure ZSTD_XXH32_hashFromCanonical; cdecl; external;
procedure ZSTD_XXH32_reset; cdecl; external;
procedure ZSTD_XXH32_update; cdecl; external;
procedure ZSTD_XXH64; cdecl; external;
procedure ZSTD_XXH64_canonicalFromHash; cdecl; external;
procedure ZSTD_XXH64_copyState; cdecl; external;
procedure ZSTD_XXH64_createState; cdecl; external;
procedure ZSTD_XXH64_digest; cdecl; external;
procedure ZSTD_XXH64_freeState; cdecl; external;
procedure ZSTD_XXH64_hashFromCanonical; cdecl; external;
procedure ZSTD_XXH64_reset; cdecl; external;
procedure ZSTD_XXH64_update; cdecl; external;
procedure ZSTD_XXH_versionNumber; cdecl; external;
procedure ZSTD_getErrorCode; cdecl; external;
procedure ZSTD_getErrorString; cdecl; external;
procedure ZSTD_isDeterministicBuild; cdecl; external;
procedure ZSTD_CCtxParams_getParameter; cdecl; external;
procedure ZSTD_CCtxParams_init; cdecl; external;
procedure ZSTD_CCtxParams_init_advanced; cdecl; external;
procedure ZSTD_CCtxParams_registerSequenceProducer; cdecl; external;
procedure ZSTD_CCtxParams_reset; cdecl; external;
procedure ZSTD_CCtxParams_setParameter; cdecl; external;
procedure ZSTD_CCtx_getParameter; cdecl; external;
procedure ZSTD_CCtx_loadDictionary_advanced; cdecl; external;
procedure ZSTD_CCtx_loadDictionary_byReference; cdecl; external;
procedure ZSTD_CCtx_refPrefix_advanced; cdecl; external;
procedure ZSTD_CCtx_refThreadPool; cdecl; external;
procedure ZSTD_CCtx_setCParams; cdecl; external;
procedure ZSTD_CCtx_setFParams; cdecl; external;
procedure ZSTD_CCtx_setParametersUsingCCtxParams; cdecl; external;
procedure ZSTD_CCtx_setParams; cdecl; external;
procedure ZSTD_CCtx_trace; cdecl; external;
procedure ZSTD_adjustCParams; cdecl; external;
procedure ZSTD_buildBlockEntropyStats; cdecl; external;
procedure ZSTD_checkCParams; cdecl; external;
procedure ZSTD_compressBegin; cdecl; external;
procedure ZSTD_compressBegin_advanced; cdecl; external;
procedure ZSTD_compressBegin_advanced_internal; cdecl; external;
procedure ZSTD_compressBegin_usingCDict; cdecl; external;
procedure ZSTD_compressBegin_usingCDict_advanced; cdecl; external;
procedure ZSTD_compressBegin_usingCDict_deprecated; cdecl; external;
procedure ZSTD_compressBegin_usingDict; cdecl; external;
procedure ZSTD_compressBlock; cdecl; external;
procedure ZSTD_compressBlock_deprecated; cdecl; external;
procedure ZSTD_compressContinue; cdecl; external;
procedure ZSTD_compressContinue_public; cdecl; external;
procedure ZSTD_compressEnd; cdecl; external;
procedure ZSTD_compressEnd_public; cdecl; external;
procedure ZSTD_compressSequences; cdecl; external;
procedure ZSTD_compressSequencesAndLiterals; cdecl; external;
procedure ZSTD_compressStream2_simpleArgs; cdecl; external;
procedure ZSTD_compress_advanced; cdecl; external;
procedure ZSTD_compress_advanced_internal; cdecl; external;
procedure ZSTD_compress_usingCDict_advanced; cdecl; external;
procedure ZSTD_convertBlockSequences; cdecl; external;
procedure ZSTD_createCCtxParams; cdecl; external;
procedure ZSTD_createCCtx_advanced; cdecl; external;
procedure ZSTD_createCDict_advanced; cdecl; external;
procedure ZSTD_createCDict_advanced2; cdecl; external;
procedure ZSTD_createCDict_byReference; cdecl; external;
procedure ZSTD_createCStream_advanced; cdecl; external;
procedure ZSTD_cycleLog; cdecl; external;
procedure ZSTD_defaultCLevel; cdecl; external;
procedure ZSTD_deriveSeqStoreChunk; cdecl; external;
procedure ZSTD_estimateCCtxSize; cdecl; external;
procedure ZSTD_estimateCCtxSize_usingCCtxParams; cdecl; external;
procedure ZSTD_estimateCCtxSize_usingCParams; cdecl; external;
procedure ZSTD_estimateCDictSize; cdecl; external;
procedure ZSTD_estimateCDictSize_advanced; cdecl; external;
procedure ZSTD_estimateCStreamSize; cdecl; external;
procedure ZSTD_estimateCStreamSize_usingCCtxParams; cdecl; external;
procedure ZSTD_estimateCStreamSize_usingCParams; cdecl; external;
procedure ZSTD_freeCCtxParams; cdecl; external;
procedure ZSTD_generateSequences; cdecl; external;
procedure ZSTD_get1BlockSummary; cdecl; external;
procedure ZSTD_getBlockSize; cdecl; external;
procedure ZSTD_getCParams; cdecl; external;
procedure ZSTD_getCParamsFromCCtxParams; cdecl; external;
procedure ZSTD_getCParamsFromCDict; cdecl; external;
procedure ZSTD_getDictID_fromCDict; cdecl; external;
procedure ZSTD_getFrameProgression; cdecl; external;
procedure ZSTD_getParams; cdecl; external;
procedure ZSTD_getSeqStore; cdecl; external;
procedure ZSTD_initCStream_advanced; cdecl; external;
procedure ZSTD_initCStream_internal; cdecl; external;
procedure ZSTD_initCStream_srcSize; cdecl; external;
procedure ZSTD_initCStream_usingCDict; cdecl; external;
procedure ZSTD_initCStream_usingCDict_advanced; cdecl; external;
procedure ZSTD_initCStream_usingDict; cdecl; external;
procedure ZSTD_initStaticCCtx; cdecl; external;
procedure ZSTD_initStaticCDict; cdecl; external;
procedure ZSTD_initStaticCStream; cdecl; external;
procedure ZSTD_invalidateRepCodes; cdecl; external;
procedure ZSTD_loadCEntropy; cdecl; external;
procedure ZSTD_mergeBlockDelimiters; cdecl; external;
procedure ZSTD_referenceExternalSequences; cdecl; external;
procedure ZSTD_registerSequenceProducer; cdecl; external;
procedure ZSTD_resetCStream; cdecl; external;
procedure ZSTD_resetSeqStore; cdecl; external;
procedure ZSTD_reset_compressedBlockState; cdecl; external;
procedure ZSTD_selectBlockCompressor; cdecl; external;
procedure ZSTD_seqToCodes; cdecl; external;
procedure ZSTD_sequenceBound; cdecl; external;
procedure ZSTD_toFlushNow; cdecl; external;
procedure ZSTD_writeLastEmptyBlock; cdecl; external;
procedure ZSTD_writeSkippableFrame; cdecl; external;
procedure convertSequences_noRepcodes; cdecl; external;
procedure ZSTD_compressLiterals; cdecl; external;
procedure ZSTD_compressRleLiteralsBlock; cdecl; external;
procedure ZSTD_noCompressLiterals; cdecl; external;
procedure ZSTD_buildCTable; cdecl; external;
procedure ZSTD_crossEntropyCost; cdecl; external;
procedure ZSTD_encodeSequences; cdecl; external;
procedure ZSTD_fseBitCost; cdecl; external;
procedure ZSTD_selectEncodingType; cdecl; external;
procedure ZSTD_compressSuperBlock; cdecl; external;
procedure ZSTD_DDict_dictContent; cdecl; external;
procedure ZSTD_DDict_dictSize; cdecl; external;
procedure ZSTD_copyDDictParameters; cdecl; external;
procedure ZSTD_createDDict_advanced; cdecl; external;
procedure ZSTD_createDDict_advanced_internal; cdecl; external;
procedure ZSTD_createDDict_byReference; cdecl; external;
procedure ZSTD_estimateDDictSize; cdecl; external;
procedure ZSTD_initStaticDDict; cdecl; external;
procedure ZSTD_DCtx_getParameter; cdecl; external;
procedure ZSTD_DCtx_loadDictionary_advanced; cdecl; external;
procedure ZSTD_DCtx_loadDictionary_byReference; cdecl; external;
procedure ZSTD_DCtx_refPrefix_advanced; cdecl; external;
procedure ZSTD_DCtx_setFormat; cdecl; external;
procedure ZSTD_DCtx_setMaxWindowSize; cdecl; external;
procedure ZSTD_createDCtx_advanced; cdecl; external;
procedure ZSTD_createDStream_advanced; cdecl; external;
procedure ZSTD_decodingBufferSize_min; cdecl; external;
procedure ZSTD_decompressBegin; cdecl; external;
procedure ZSTD_decompressBegin_usingDDict; cdecl; external;
procedure ZSTD_decompressBegin_usingDict; cdecl; external;
procedure ZSTD_decompressBound; cdecl; external;
procedure ZSTD_decompressContinue; cdecl; external;
procedure ZSTD_decompressStream_simpleArgs; cdecl; external;
procedure ZSTD_decompressionMargin; cdecl; external;
procedure ZSTD_estimateDCtxSize; cdecl; external;
procedure ZSTD_estimateDStreamSize; cdecl; external;
procedure ZSTD_estimateDStreamSize_fromFrame; cdecl; external;
procedure ZSTD_findDecompressedSize; cdecl; external;
procedure ZSTD_frameHeaderSize; cdecl; external;
procedure ZSTD_getFrameHeader; cdecl; external;
procedure ZSTD_getFrameHeader_advanced; cdecl; external;
procedure ZSTD_initDStream_usingDDict; cdecl; external;
procedure ZSTD_initDStream_usingDict; cdecl; external;
procedure ZSTD_initStaticDCtx; cdecl; external;
procedure ZSTD_initStaticDStream; cdecl; external;
procedure ZSTD_insertBlock; cdecl; external;
procedure ZSTD_isFrame; cdecl; external;
procedure ZSTD_isSkippableFrame; cdecl; external;
procedure ZSTD_loadDEntropy; cdecl; external;
procedure ZSTD_nextInputType; cdecl; external;
procedure ZSTD_nextSrcSizeToDecompress; cdecl; external;
procedure ZSTD_readSkippableFrame; cdecl; external;
procedure ZSTD_resetDStream; cdecl; external;
procedure ZSTD_buildFSETable; cdecl; external;
procedure ZSTD_checkContinuity; cdecl; external;
procedure ZSTD_decodeLiteralsBlock_wrapper; cdecl; external;
procedure ZSTD_decodeSeqHeaders; cdecl; external;
procedure ZSTD_decompressBlock; cdecl; external;
procedure ZSTD_decompressBlock_deprecated; cdecl; external;
procedure ZSTD_decompressBlock_internal; cdecl; external;
procedure ZSTD_getcBlockSize; cdecl; external;
procedure ZSTD_compressBlock_doubleFast; cdecl; external;
procedure ZSTD_compressBlock_doubleFast_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_doubleFast_extDict; cdecl; external;
procedure ZSTD_fillDoubleHashTable; cdecl; external;
procedure ZSTD_compressBlock_fast; cdecl; external;
procedure ZSTD_compressBlock_fast_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_fast_extDict; cdecl; external;
procedure ZSTD_fillHashTable; cdecl; external;
procedure ZSTD_compressBlock_btlazy2; cdecl; external;
procedure ZSTD_compressBlock_btlazy2_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_btlazy2_extDict; cdecl; external;
procedure ZSTD_compressBlock_greedy; cdecl; external;
procedure ZSTD_compressBlock_greedy_dedicatedDictSearch; cdecl; external;
procedure ZSTD_compressBlock_greedy_dedicatedDictSearch_row; cdecl; external;
procedure ZSTD_compressBlock_greedy_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_greedy_dictMatchState_row; cdecl; external;
procedure ZSTD_compressBlock_greedy_extDict; cdecl; external;
procedure ZSTD_compressBlock_greedy_extDict_row; cdecl; external;
procedure ZSTD_compressBlock_greedy_row; cdecl; external;
procedure ZSTD_compressBlock_lazy; cdecl; external;
procedure ZSTD_compressBlock_lazy2; cdecl; external;
procedure ZSTD_compressBlock_lazy2_dedicatedDictSearch; cdecl; external;
procedure ZSTD_compressBlock_lazy2_dedicatedDictSearch_row; cdecl; external;
procedure ZSTD_compressBlock_lazy2_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_lazy2_dictMatchState_row; cdecl; external;
procedure ZSTD_compressBlock_lazy2_extDict; cdecl; external;
procedure ZSTD_compressBlock_lazy2_extDict_row; cdecl; external;
procedure ZSTD_compressBlock_lazy2_row; cdecl; external;
procedure ZSTD_compressBlock_lazy_dedicatedDictSearch; cdecl; external;
procedure ZSTD_compressBlock_lazy_dedicatedDictSearch_row; cdecl; external;
procedure ZSTD_compressBlock_lazy_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_lazy_dictMatchState_row; cdecl; external;
procedure ZSTD_compressBlock_lazy_extDict; cdecl; external;
procedure ZSTD_compressBlock_lazy_extDict_row; cdecl; external;
procedure ZSTD_compressBlock_lazy_row; cdecl; external;
procedure ZSTD_dedicatedDictSearch_lazy_loadDictionary; cdecl; external;
procedure ZSTD_insertAndFindFirstIndex; cdecl; external;
procedure ZSTD_row_update; cdecl; external;
procedure ZSTD_ldm_adjustParameters; cdecl; external;
procedure ZSTD_ldm_blockCompress; cdecl; external;
procedure ZSTD_ldm_fillHashTable; cdecl; external;
procedure ZSTD_ldm_gear_feed; cdecl; external;
procedure ZSTD_ldm_gear_reset; cdecl; external;
procedure ZSTD_ldm_generateSequences; cdecl; external;
procedure ZSTD_ldm_getMaxNbSeq; cdecl; external;
procedure ZSTD_ldm_getTableSize; cdecl; external;
procedure ZSTD_ldm_skipRawSeqStoreBytes; cdecl; external;
procedure ZSTD_ldm_skipSequences; cdecl; external;
procedure ZSTD_compressBlock_btopt; cdecl; external;
procedure ZSTD_compressBlock_btopt_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_btopt_extDict; cdecl; external;
procedure ZSTD_compressBlock_btultra; cdecl; external;
procedure ZSTD_compressBlock_btultra2; cdecl; external;
procedure ZSTD_compressBlock_btultra_dictMatchState; cdecl; external;
procedure ZSTD_compressBlock_btultra_extDict; cdecl; external;
procedure ZSTD_updateTree; cdecl; external;
procedure ZSTD_splitBlock; cdecl; external;

implementation

(*
  {$L entropy_common.o}
  {$L error_private.o}
  {$L fse_decompress.o}
  {$L xxhash.o}
  {$L zstd_common.o}
  {$L fse_compress.o}
  {$L hist.o}
  {$L huf_compress.o}
  {$L zstd_compress.o}
  {$L zstd_compress_literals.o}
  {$L zstd_compress_sequences.o}
  {$L zstd_compress_superblock.o}
  {$L zstd_double_fast.o}
  {$L zstd_fast.o}
  {$L zstd_lazy.o}
  {$L zstd_ldm.o}
  {$L zstd_opt.o}
  {$L zstd_preSplit.o}
  {$L huf_decompress.o}
  {$L zstd_ddict.o}
  {$L zstd_decompress.o}
  {$L zstd_decompress_block.o}
  {$L huf_decompress_amd64.o}
*)
{$IFDEF ARM64EC}
  {$L ..\Static\ZStd\arm64\entropy_common.o}
  {$L ..\Static\ZStd\arm64\error_private.o}
  {$L ..\Static\ZStd\arm64\fse_decompress.o}
  {$L ..\Static\ZStd\arm64\xxhash.o}
  {$L ..\Static\ZStd\arm64\zstd_common.o}
  {$L ..\Static\ZStd\arm64\fse_compress.o}
  {$L ..\Static\ZStd\arm64\hist.o}
  {$L ..\Static\ZStd\arm64\huf_compress.o}
  {$L ..\Static\ZStd\arm64\zstd_compress.o}
  {$L ..\Static\ZStd\arm64\zstd_compress_literals.o}
  {$L ..\Static\ZStd\arm64\zstd_compress_sequences.o}
  {$L ..\Static\ZStd\arm64\zstd_compress_superblock.o}
  {$L ..\Static\ZStd\arm64\zstd_double_fast.o}
  {$L ..\Static\ZStd\arm64\zstd_fast.o}
  {$L ..\Static\ZStd\arm64\zstd_lazy.o}
  {$L ..\Static\ZStd\arm64\zstd_ldm.o}
  {$L ..\Static\ZStd\arm64\zstd_opt.o}
  {$L ..\Static\ZStd\arm64\zstd_preSplit.o}
  {$L ..\Static\ZStd\arm64\huf_decompress.o}
  {$L ..\Static\ZStd\arm64\zstd_ddict.o}
  {$L ..\Static\ZStd\arm64\zstd_decompress.o}
  {$L ..\Static\ZStd\arm64\zstd_decompress_block.o}
  {$L ..\Static\ZStd\arm64\huf_decompress_amd64.o}
{$ELSE }
  {$L ..\Static\ZStd\x64\entropy_common.o}
  {$L ..\Static\ZStd\x64\error_private.o}
  {$L ..\Static\ZStd\x64\fse_decompress.o}
  {$L ..\Static\ZStd\x64\xxhash.o}
  {$L ..\Static\ZStd\x64\zstd_common.o}
  {$L ..\Static\ZStd\x64\fse_compress.o}
  {$L ..\Static\ZStd\x64\hist.o}
  {$L ..\Static\ZStd\x64\huf_compress.o}
  {$L ..\Static\ZStd\x64\zstd_compress.o}
  {$L ..\Static\ZStd\x64\zstd_compress_literals.o}
  {$L ..\Static\ZStd\x64\zstd_compress_sequences.o}
  {$L ..\Static\ZStd\x64\zstd_compress_superblock.o}
  {$L ..\Static\ZStd\x64\zstd_double_fast.o}
  {$L ..\Static\ZStd\x64\zstd_fast.o}
  {$L ..\Static\ZStd\x64\zstd_lazy.o}
  {$L ..\Static\ZStd\x64\zstd_ldm.o}
  {$L ..\Static\ZStd\x64\zstd_opt.o}
  {$L ..\Static\ZStd\x64\zstd_preSplit.o}
  {$L ..\Static\ZStd\x64\huf_decompress.o}
  {$L ..\Static\ZStd\x64\zstd_ddict.o}
  {$L ..\Static\ZStd\x64\zstd_decompress.o}
  {$L ..\Static\ZStd\x64\zstd_decompress_block.o}
  {$L ..\Static\ZStd\x64\huf_decompress_amd64.o}
{$ENDIF ARM}

function malloc(Size: NativeUInt): Pointer; cdecl;
begin
  if Size = 0 then
    Size := 1;
  GetMem(Result, Size);
end;

procedure free(P: Pointer); cdecl;
begin
  if P <> nil then
    FreeMem(P);
end;

function calloc(Nmemb, Size: NativeUInt): Pointer; cdecl;
var
  N: NativeUInt;
begin
  N := Nmemb * Size;
  if N = 0 then
    N := 1;
  Result := AllocMem(N);
end;

function memcpy(Dest, Src: Pointer; N: NativeUInt): Pointer; cdecl;
begin
  if (N > 0) and (Dest <> nil) and (Src <> nil) then
    Move(Src^, Dest^, N);
  Result := Dest;
end;

function memmove(Dest, Src: Pointer; N: NativeUInt): Pointer; cdecl;
begin
  if (N > 0) and (Dest <> nil) and (Src <> nil) then
    Move(Src^, Dest^, N);
  Result := Dest;
end;

function memset(Dest: Pointer; C: Integer; N: NativeUInt): Pointer; cdecl;
begin
  if (N > 0) and (Dest <> nil) then
    FillChar(Dest^, N, Byte(C));
  Result := Dest;
end;

{$IFNDEF FPC}
{ MinGW stack probe. RAX = bytes. .NOFRAME: no Pascal prologue. }
procedure ___chkstk_ms;
asm
  .NOFRAME
  push rcx
  push rax
  cmp rax, $1000
  lea rcx, [rsp+$18]
  jb @last
@loop:
  sub rcx, $1000
  or qword ptr [rcx], 0
  sub rax, $1000
  cmp rax, $1000
  ja @loop
@last:
  sub rcx, rax
  or qword ptr [rcx], 0
  pop rax
  pop rcx
  ret
end;
{$ELSE FPC}
{ MinGW/MSVC stack probe. RAX = bytes. Must not build a Pascal frame. }
//procedure ___chkstk_ms; assembler; nostackframe;
//asm
{$ENDIF FPC}

const
  ZSTD_error_no_error                      = 0;
  ZSTD_error_GENERIC                       = 1;
  ZSTD_error_prefix_unknown                = 10;
  ZSTD_error_version_unsupported           = 12;
  ZSTD_error_frameParameter_unsupported    = 14;
  ZSTD_error_frameParameter_windowTooLarge = 16;
  ZSTD_error_corruption_detected           = 20;
  ZSTD_error_checksum_wrong                = 22;
  ZSTD_error_dictionary_corrupted          = 30;
  ZSTD_error_dictionary_wrong              = 32;
  ZSTD_error_dictionaryCreation_failed     = 34;
  ZSTD_error_parameter_unsupported         = 40;
  ZSTD_error_parameter_outOfBound          = 42;
  ZSTD_error_tableLog_tooLarge             = 44;
  ZSTD_error_maxSymbolValue_tooLarge       = 46;
  ZSTD_error_maxSymbolValue_tooSmall       = 48;
  ZSTD_error_stage_wrong                   = 60;
  ZSTD_error_init_missing                  = 62;
  ZSTD_error_memory_allocation             = 64;
  ZSTD_error_workSpace_tooSmall            = 66;
  ZSTD_error_dstSize_tooSmall              = 70;
  ZSTD_error_srcSize_wrong                 = 72;
  ZSTD_error_dstBuffer_null                = 74;

function GetExceptionMessage(const AFunctionName: string; ACode: size_t): string;
begin
  Result := AFunctionName + ' failed with error ' + IntToStr(ACode) +
            ': ' + string(ZSTD_getErrorName(ACode));
end;

constructor EZSTDException.Create(const AFunctionName: string; ACode: size_t);
begin
  FCode := ACode;
  inherited Create(GetExceptionMessage(AFunctionName, ACode));
end;

procedure ZSTDError(const AFunctionName: string; ACode: size_t);
begin
  case size_t(-ACode) of   // error codes are returned as (size_t)(-code)
    ZSTD_error_frameParameter_windowTooLarge,
    ZSTD_error_memory_allocation:
      raise EOutOfMemory.Create(GetExceptionMessage(AFunctionName, ACode));
  else
    raise EZSTDException.Create(AFunctionName, ACode);
  end;
end;

function ZSTDCheck(const AFunctionName: string; ACode: size_t): size_t;
begin
  Result := ACode;
  if ZSTD_isError(ACode) <> 0 then
    ZSTDError(AFunctionName, ACode);
end;

var
  ZSTD_ForceLink: array[0..356] of Pointer;

initialization
  ZSTD_ForceLink[0] := @malloc;
  ZSTD_ForceLink[1] := @free;
  ZSTD_ForceLink[2] := @calloc;
  ZSTD_ForceLink[3] := @memcpy;
  ZSTD_ForceLink[4] := @memmove;
  ZSTD_ForceLink[5] := @memset;
  //ZSTD_ForceLink[6] := @___chkstk_ms;
  ZSTD_ForceLink[7] := @ZSTD_getErrorName;
  ZSTD_ForceLink[8] := @ZSTD_isError;
  ZSTD_ForceLink[9] := @ZSTD_versionNumber;
  ZSTD_ForceLink[10] := @ZSTD_versionString;
  ZSTD_ForceLink[11] := @ZSTD_CCtx_loadDictionary;
  ZSTD_ForceLink[12] := @ZSTD_CCtx_refCDict;
  ZSTD_ForceLink[13] := @ZSTD_CCtx_refPrefix;
  ZSTD_ForceLink[14] := @ZSTD_CCtx_reset;
  ZSTD_ForceLink[15] := @ZSTD_CCtx_setParameter;
  ZSTD_ForceLink[16] := @ZSTD_CCtx_setPledgedSrcSize;
  ZSTD_ForceLink[17] := @ZSTD_CStreamInSize;
  ZSTD_ForceLink[18] := @ZSTD_CStreamOutSize;
  ZSTD_ForceLink[19] := @ZSTD_cParam_getBounds;
  ZSTD_ForceLink[20] := @ZSTD_compress;
  ZSTD_ForceLink[21] := @ZSTD_compress2;
  ZSTD_ForceLink[22] := @ZSTD_compressBound;
  ZSTD_ForceLink[23] := @ZSTD_compressCCtx;
  ZSTD_ForceLink[24] := @ZSTD_compressStream;
  ZSTD_ForceLink[25] := @ZSTD_compressStream2;
  ZSTD_ForceLink[26] := @ZSTD_compress_usingCDict;
  ZSTD_ForceLink[27] := @ZSTD_compress_usingDict;
  ZSTD_ForceLink[28] := @ZSTD_createCCtx;
  ZSTD_ForceLink[29] := @ZSTD_createCDict;
  ZSTD_ForceLink[30] := @ZSTD_createCStream;
  ZSTD_ForceLink[31] := @ZSTD_endStream;
  ZSTD_ForceLink[32] := @ZSTD_flushStream;
  ZSTD_ForceLink[33] := @ZSTD_freeCCtx;
  ZSTD_ForceLink[34] := @ZSTD_freeCDict;
  ZSTD_ForceLink[35] := @ZSTD_freeCStream;
  ZSTD_ForceLink[36] := @ZSTD_initCStream;
  ZSTD_ForceLink[37] := @ZSTD_maxCLevel;
  ZSTD_ForceLink[38] := @ZSTD_minCLevel;
  ZSTD_ForceLink[39] := @ZSTD_sizeof_CCtx;
  ZSTD_ForceLink[40] := @ZSTD_sizeof_CDict;
  ZSTD_ForceLink[41] := @ZSTD_sizeof_CStream;
  ZSTD_ForceLink[42] := @ZSTD_createDDict;
  ZSTD_ForceLink[43] := @ZSTD_freeDDict;
  ZSTD_ForceLink[44] := @ZSTD_getDictID_fromDDict;
  ZSTD_ForceLink[45] := @ZSTD_sizeof_DDict;
  ZSTD_ForceLink[46] := @ZSTD_DCtx_loadDictionary;
  ZSTD_ForceLink[47] := @ZSTD_DCtx_refDDict;
  ZSTD_ForceLink[48] := @ZSTD_DCtx_refPrefix;
  ZSTD_ForceLink[49] := @ZSTD_DCtx_reset;
  ZSTD_ForceLink[50] := @ZSTD_DCtx_setParameter;
  ZSTD_ForceLink[51] := @ZSTD_DStreamInSize;
  ZSTD_ForceLink[52] := @ZSTD_DStreamOutSize;
  ZSTD_ForceLink[53] := @ZSTD_createDCtx;
  ZSTD_ForceLink[54] := @ZSTD_createDStream;
  ZSTD_ForceLink[55] := @ZSTD_dParam_getBounds;
  ZSTD_ForceLink[56] := @ZSTD_decompress;
  ZSTD_ForceLink[57] := @ZSTD_decompressDCtx;
  ZSTD_ForceLink[58] := @ZSTD_decompressStream;
  ZSTD_ForceLink[59] := @ZSTD_decompress_usingDDict;
  ZSTD_ForceLink[60] := @ZSTD_decompress_usingDict;
  ZSTD_ForceLink[61] := @ZSTD_findFrameCompressedSize;
  ZSTD_ForceLink[62] := @ZSTD_freeDCtx;
  ZSTD_ForceLink[63] := @ZSTD_freeDStream;
  ZSTD_ForceLink[64] := @ZSTD_getDecompressedSize;
  ZSTD_ForceLink[65] := @ZSTD_getDictID_fromDict;
  ZSTD_ForceLink[66] := @ZSTD_getDictID_fromFrame;
  ZSTD_ForceLink[67] := @ZSTD_getFrameContentSize;
  ZSTD_ForceLink[68] := @ZSTD_initDStream;
  ZSTD_ForceLink[69] := @ZSTD_sizeof_DCtx;
  ZSTD_ForceLink[70] := @ZSTD_sizeof_DStream;
  ZSTD_ForceLink[71] := @FSE_getErrorName;
  ZSTD_ForceLink[72] := @FSE_isError;
  ZSTD_ForceLink[73] := @FSE_readNCount;
  ZSTD_ForceLink[74] := @FSE_readNCount_bmi2;
  ZSTD_ForceLink[75] := @FSE_versionNumber;
  ZSTD_ForceLink[76] := @HUF_getErrorName;
  ZSTD_ForceLink[77] := @HUF_isError;
  ZSTD_ForceLink[78] := @HUF_readStats;
  ZSTD_ForceLink[79] := @HUF_readStats_wksp;
  ZSTD_ForceLink[80] := @ERR_getErrorString;
  ZSTD_ForceLink[81] := @FSE_NCountWriteBound;
  ZSTD_ForceLink[82] := @FSE_buildCTable_rle;
  ZSTD_ForceLink[83] := @FSE_buildCTable_wksp;
  ZSTD_ForceLink[84] := @FSE_compressBound;
  ZSTD_ForceLink[85] := @FSE_compress_usingCTable;
  ZSTD_ForceLink[86] := @FSE_normalizeCount;
  ZSTD_ForceLink[87] := @FSE_optimalTableLog;
  ZSTD_ForceLink[88] := @FSE_optimalTableLog_internal;
  ZSTD_ForceLink[89] := @FSE_writeNCount;
  ZSTD_ForceLink[90] := @FSE_buildDTable_wksp;
  ZSTD_ForceLink[91] := @FSE_decompress_wksp_bmi2;
  ZSTD_ForceLink[92] := @HIST_add;
  ZSTD_ForceLink[93] := @HIST_count;
  ZSTD_ForceLink[94] := @HIST_countFast;
  ZSTD_ForceLink[95] := @HIST_countFast_wksp;
  ZSTD_ForceLink[96] := @HIST_count_simple;
  ZSTD_ForceLink[97] := @HIST_count_wksp;
  ZSTD_ForceLink[98] := @HIST_isError;
  ZSTD_ForceLink[99] := @HUF_buildCTable_wksp;
  ZSTD_ForceLink[100] := @HUF_cardinality;
  ZSTD_ForceLink[101] := @HUF_compress1X_repeat;
  ZSTD_ForceLink[102] := @HUF_compress1X_usingCTable;
  ZSTD_ForceLink[103] := @HUF_compress4X_repeat;
  ZSTD_ForceLink[104] := @HUF_compress4X_usingCTable;
  ZSTD_ForceLink[105] := @HUF_compressBound;
  ZSTD_ForceLink[106] := @HUF_estimateCompressedSize;
  ZSTD_ForceLink[107] := @HUF_getNbBitsFromCTable;
  ZSTD_ForceLink[108] := @HUF_minTableLog;
  ZSTD_ForceLink[109] := @HUF_optimalTableLog;
  ZSTD_ForceLink[110] := @HUF_readCTable;
  ZSTD_ForceLink[111] := @HUF_readCTableHeader;
  ZSTD_ForceLink[112] := @HUF_validateCTable;
  ZSTD_ForceLink[113] := @HUF_writeCTable_wksp;
  ZSTD_ForceLink[114] := @HUF_decompress1X1_DCtx_wksp;
  ZSTD_ForceLink[115] := @HUF_decompress1X2_DCtx_wksp;
  ZSTD_ForceLink[116] := @HUF_decompress1X_DCtx_wksp;
  ZSTD_ForceLink[117] := @HUF_decompress1X_usingDTable;
  ZSTD_ForceLink[118] := @HUF_decompress4X_hufOnly_wksp;
  ZSTD_ForceLink[119] := @HUF_decompress4X_usingDTable;
  ZSTD_ForceLink[120] := @HUF_readDTableX1_wksp;
  ZSTD_ForceLink[121] := @HUF_readDTableX2_wksp;
  ZSTD_ForceLink[122] := @HUF_selectDecoder;
  ZSTD_ForceLink[123] := @HUF_decompress4X1_usingDTable_internal_fast_asm_loop;
  ZSTD_ForceLink[124] := @HUF_decompress4X2_usingDTable_internal_fast_asm_loop;
  ZSTD_ForceLink[125] := @_HUF_decompress4X1_usingDTable_internal_fast_asm_loop;
  ZSTD_ForceLink[126] := @_HUF_decompress4X2_usingDTable_internal_fast_asm_loop;
  ZSTD_ForceLink[127] := @ZSTD_XXH32;
  ZSTD_ForceLink[128] := @ZSTD_XXH32_canonicalFromHash;
  ZSTD_ForceLink[129] := @ZSTD_XXH32_copyState;
  ZSTD_ForceLink[130] := @ZSTD_XXH32_createState;
  ZSTD_ForceLink[131] := @ZSTD_XXH32_digest;
  ZSTD_ForceLink[132] := @ZSTD_XXH32_freeState;
  ZSTD_ForceLink[133] := @ZSTD_XXH32_hashFromCanonical;
  ZSTD_ForceLink[134] := @ZSTD_XXH32_reset;
  ZSTD_ForceLink[135] := @ZSTD_XXH32_update;
  ZSTD_ForceLink[136] := @ZSTD_XXH64;
  ZSTD_ForceLink[137] := @ZSTD_XXH64_canonicalFromHash;
  ZSTD_ForceLink[138] := @ZSTD_XXH64_copyState;
  ZSTD_ForceLink[139] := @ZSTD_XXH64_createState;
  ZSTD_ForceLink[140] := @ZSTD_XXH64_digest;
  ZSTD_ForceLink[141] := @ZSTD_XXH64_freeState;
  ZSTD_ForceLink[142] := @ZSTD_XXH64_hashFromCanonical;
  ZSTD_ForceLink[143] := @ZSTD_XXH64_reset;
  ZSTD_ForceLink[144] := @ZSTD_XXH64_update;
  ZSTD_ForceLink[145] := @ZSTD_XXH_versionNumber;
  ZSTD_ForceLink[146] := @ZSTD_getErrorCode;
  ZSTD_ForceLink[147] := @ZSTD_getErrorString;
  ZSTD_ForceLink[148] := @ZSTD_isDeterministicBuild;
  ZSTD_ForceLink[149] := @ZSTD_CCtxParams_getParameter;
  ZSTD_ForceLink[150] := @ZSTD_CCtxParams_init;
  ZSTD_ForceLink[151] := @ZSTD_CCtxParams_init_advanced;
  ZSTD_ForceLink[152] := @ZSTD_CCtxParams_registerSequenceProducer;
  ZSTD_ForceLink[153] := @ZSTD_CCtxParams_reset;
  ZSTD_ForceLink[154] := @ZSTD_CCtxParams_setParameter;
  ZSTD_ForceLink[155] := @ZSTD_CCtx_getParameter;
  ZSTD_ForceLink[156] := @ZSTD_CCtx_loadDictionary_advanced;
  ZSTD_ForceLink[157] := @ZSTD_CCtx_loadDictionary_byReference;
  ZSTD_ForceLink[158] := @ZSTD_CCtx_refPrefix_advanced;
  ZSTD_ForceLink[159] := @ZSTD_CCtx_refThreadPool;
  ZSTD_ForceLink[160] := @ZSTD_CCtx_setCParams;
  ZSTD_ForceLink[161] := @ZSTD_CCtx_setFParams;
  ZSTD_ForceLink[162] := @ZSTD_CCtx_setParametersUsingCCtxParams;
  ZSTD_ForceLink[163] := @ZSTD_CCtx_setParams;
  ZSTD_ForceLink[164] := @ZSTD_CCtx_trace;
  ZSTD_ForceLink[165] := @ZSTD_adjustCParams;
  ZSTD_ForceLink[166] := @ZSTD_buildBlockEntropyStats;
  ZSTD_ForceLink[167] := @ZSTD_checkCParams;
  ZSTD_ForceLink[168] := @ZSTD_compressBegin;
  ZSTD_ForceLink[169] := @ZSTD_compressBegin_advanced;
  ZSTD_ForceLink[170] := @ZSTD_compressBegin_advanced_internal;
  ZSTD_ForceLink[171] := @ZSTD_compressBegin_usingCDict;
  ZSTD_ForceLink[172] := @ZSTD_compressBegin_usingCDict_advanced;
  ZSTD_ForceLink[173] := @ZSTD_compressBegin_usingCDict_deprecated;
  ZSTD_ForceLink[174] := @ZSTD_compressBegin_usingDict;
  ZSTD_ForceLink[175] := @ZSTD_compressBlock;
  ZSTD_ForceLink[176] := @ZSTD_compressBlock_deprecated;
  ZSTD_ForceLink[177] := @ZSTD_compressContinue;
  ZSTD_ForceLink[178] := @ZSTD_compressContinue_public;
  ZSTD_ForceLink[179] := @ZSTD_compressEnd;
  ZSTD_ForceLink[180] := @ZSTD_compressEnd_public;
  ZSTD_ForceLink[181] := @ZSTD_compressSequences;
  ZSTD_ForceLink[182] := @ZSTD_compressSequencesAndLiterals;
  ZSTD_ForceLink[183] := @ZSTD_compressStream2_simpleArgs;
  ZSTD_ForceLink[184] := @ZSTD_compress_advanced;
  ZSTD_ForceLink[185] := @ZSTD_compress_advanced_internal;
  ZSTD_ForceLink[186] := @ZSTD_compress_usingCDict_advanced;
  ZSTD_ForceLink[187] := @ZSTD_convertBlockSequences;
  ZSTD_ForceLink[188] := @ZSTD_createCCtxParams;
  ZSTD_ForceLink[189] := @ZSTD_createCCtx_advanced;
  ZSTD_ForceLink[190] := @ZSTD_createCDict_advanced;
  ZSTD_ForceLink[191] := @ZSTD_createCDict_advanced2;
  ZSTD_ForceLink[192] := @ZSTD_createCDict_byReference;
  ZSTD_ForceLink[193] := @ZSTD_createCStream_advanced;
  ZSTD_ForceLink[194] := @ZSTD_cycleLog;
  ZSTD_ForceLink[195] := @ZSTD_defaultCLevel;
  ZSTD_ForceLink[196] := @ZSTD_deriveSeqStoreChunk;
  ZSTD_ForceLink[197] := @ZSTD_estimateCCtxSize;
  ZSTD_ForceLink[198] := @ZSTD_estimateCCtxSize_usingCCtxParams;
  ZSTD_ForceLink[199] := @ZSTD_estimateCCtxSize_usingCParams;
  ZSTD_ForceLink[200] := @ZSTD_estimateCDictSize;
  ZSTD_ForceLink[201] := @ZSTD_estimateCDictSize_advanced;
  ZSTD_ForceLink[202] := @ZSTD_estimateCStreamSize;
  ZSTD_ForceLink[203] := @ZSTD_estimateCStreamSize_usingCCtxParams;
  ZSTD_ForceLink[204] := @ZSTD_estimateCStreamSize_usingCParams;
  ZSTD_ForceLink[205] := @ZSTD_freeCCtxParams;
  ZSTD_ForceLink[206] := @ZSTD_generateSequences;
  ZSTD_ForceLink[207] := @ZSTD_get1BlockSummary;
  ZSTD_ForceLink[208] := @ZSTD_getBlockSize;
  ZSTD_ForceLink[209] := @ZSTD_getCParams;
  ZSTD_ForceLink[210] := @ZSTD_getCParamsFromCCtxParams;
  ZSTD_ForceLink[211] := @ZSTD_getCParamsFromCDict;
  ZSTD_ForceLink[212] := @ZSTD_getDictID_fromCDict;
  ZSTD_ForceLink[213] := @ZSTD_getFrameProgression;
  ZSTD_ForceLink[214] := @ZSTD_getParams;
  ZSTD_ForceLink[215] := @ZSTD_getSeqStore;
  ZSTD_ForceLink[216] := @ZSTD_initCStream_advanced;
  ZSTD_ForceLink[217] := @ZSTD_initCStream_internal;
  ZSTD_ForceLink[218] := @ZSTD_initCStream_srcSize;
  ZSTD_ForceLink[219] := @ZSTD_initCStream_usingCDict;
  ZSTD_ForceLink[220] := @ZSTD_initCStream_usingCDict_advanced;
  ZSTD_ForceLink[221] := @ZSTD_initCStream_usingDict;
  ZSTD_ForceLink[222] := @ZSTD_initStaticCCtx;
  ZSTD_ForceLink[223] := @ZSTD_initStaticCDict;
  ZSTD_ForceLink[224] := @ZSTD_initStaticCStream;
  ZSTD_ForceLink[225] := @ZSTD_invalidateRepCodes;
  ZSTD_ForceLink[226] := @ZSTD_loadCEntropy;
  ZSTD_ForceLink[227] := @ZSTD_mergeBlockDelimiters;
  ZSTD_ForceLink[228] := @ZSTD_referenceExternalSequences;
  ZSTD_ForceLink[229] := @ZSTD_registerSequenceProducer;
  ZSTD_ForceLink[230] := @ZSTD_resetCStream;
  ZSTD_ForceLink[231] := @ZSTD_resetSeqStore;
  ZSTD_ForceLink[232] := @ZSTD_reset_compressedBlockState;
  ZSTD_ForceLink[233] := @ZSTD_selectBlockCompressor;
  ZSTD_ForceLink[234] := @ZSTD_seqToCodes;
  ZSTD_ForceLink[235] := @ZSTD_sequenceBound;
  ZSTD_ForceLink[236] := @ZSTD_toFlushNow;
  ZSTD_ForceLink[237] := @ZSTD_writeLastEmptyBlock;
  ZSTD_ForceLink[238] := @ZSTD_writeSkippableFrame;
  ZSTD_ForceLink[239] := @convertSequences_noRepcodes;
  ZSTD_ForceLink[240] := @ZSTD_compressLiterals;
  ZSTD_ForceLink[241] := @ZSTD_compressRleLiteralsBlock;
  ZSTD_ForceLink[242] := @ZSTD_noCompressLiterals;
  ZSTD_ForceLink[243] := @ZSTD_buildCTable;
  ZSTD_ForceLink[244] := @ZSTD_crossEntropyCost;
  ZSTD_ForceLink[245] := @ZSTD_encodeSequences;
  ZSTD_ForceLink[246] := @ZSTD_fseBitCost;
  ZSTD_ForceLink[247] := @ZSTD_selectEncodingType;
  ZSTD_ForceLink[248] := @ZSTD_compressSuperBlock;
  ZSTD_ForceLink[249] := @ZSTD_DDict_dictContent;
  ZSTD_ForceLink[250] := @ZSTD_DDict_dictSize;
  ZSTD_ForceLink[251] := @ZSTD_copyDDictParameters;
  ZSTD_ForceLink[252] := @ZSTD_createDDict_advanced;
  ZSTD_ForceLink[253] := @ZSTD_createDDict_advanced_internal;
  ZSTD_ForceLink[254] := @ZSTD_createDDict_byReference;
  ZSTD_ForceLink[255] := @ZSTD_estimateDDictSize;
  ZSTD_ForceLink[256] := @ZSTD_initStaticDDict;
  ZSTD_ForceLink[257] := @ZSTD_DCtx_getParameter;
  ZSTD_ForceLink[258] := @ZSTD_DCtx_loadDictionary_advanced;
  ZSTD_ForceLink[259] := @ZSTD_DCtx_loadDictionary_byReference;
  ZSTD_ForceLink[260] := @ZSTD_DCtx_refPrefix_advanced;
  ZSTD_ForceLink[261] := @ZSTD_DCtx_setFormat;
  ZSTD_ForceLink[262] := @ZSTD_DCtx_setMaxWindowSize;
  ZSTD_ForceLink[263] := @ZSTD_createDCtx_advanced;
  ZSTD_ForceLink[264] := @ZSTD_createDStream_advanced;
  ZSTD_ForceLink[265] := @ZSTD_decodingBufferSize_min;
  ZSTD_ForceLink[266] := @ZSTD_decompressBegin;
  ZSTD_ForceLink[267] := @ZSTD_decompressBegin_usingDDict;
  ZSTD_ForceLink[268] := @ZSTD_decompressBegin_usingDict;
  ZSTD_ForceLink[269] := @ZSTD_decompressBound;
  ZSTD_ForceLink[270] := @ZSTD_decompressContinue;
  ZSTD_ForceLink[271] := @ZSTD_decompressStream_simpleArgs;
  ZSTD_ForceLink[272] := @ZSTD_decompressionMargin;
  ZSTD_ForceLink[273] := @ZSTD_estimateDCtxSize;
  ZSTD_ForceLink[274] := @ZSTD_estimateDStreamSize;
  ZSTD_ForceLink[275] := @ZSTD_estimateDStreamSize_fromFrame;
  ZSTD_ForceLink[276] := @ZSTD_findDecompressedSize;
  ZSTD_ForceLink[277] := @ZSTD_frameHeaderSize;
  ZSTD_ForceLink[278] := @ZSTD_getFrameHeader;
  ZSTD_ForceLink[279] := @ZSTD_getFrameHeader_advanced;
  ZSTD_ForceLink[280] := @ZSTD_initDStream_usingDDict;
  ZSTD_ForceLink[281] := @ZSTD_initDStream_usingDict;
  ZSTD_ForceLink[282] := @ZSTD_initStaticDCtx;
  ZSTD_ForceLink[283] := @ZSTD_initStaticDStream;
  ZSTD_ForceLink[284] := @ZSTD_insertBlock;
  ZSTD_ForceLink[285] := @ZSTD_isFrame;
  ZSTD_ForceLink[286] := @ZSTD_isSkippableFrame;
  ZSTD_ForceLink[287] := @ZSTD_loadDEntropy;
  ZSTD_ForceLink[288] := @ZSTD_nextInputType;
  ZSTD_ForceLink[289] := @ZSTD_nextSrcSizeToDecompress;
  ZSTD_ForceLink[290] := @ZSTD_readSkippableFrame;
  ZSTD_ForceLink[291] := @ZSTD_resetDStream;
  ZSTD_ForceLink[292] := @ZSTD_buildFSETable;
  ZSTD_ForceLink[293] := @ZSTD_checkContinuity;
  ZSTD_ForceLink[294] := @ZSTD_decodeLiteralsBlock_wrapper;
  ZSTD_ForceLink[295] := @ZSTD_decodeSeqHeaders;
  ZSTD_ForceLink[296] := @ZSTD_decompressBlock;
  ZSTD_ForceLink[297] := @ZSTD_decompressBlock_deprecated;
  ZSTD_ForceLink[298] := @ZSTD_decompressBlock_internal;
  ZSTD_ForceLink[299] := @ZSTD_getcBlockSize;
  ZSTD_ForceLink[300] := @ZSTD_compressBlock_doubleFast;
  ZSTD_ForceLink[301] := @ZSTD_compressBlock_doubleFast_dictMatchState;
  ZSTD_ForceLink[302] := @ZSTD_compressBlock_doubleFast_extDict;
  ZSTD_ForceLink[303] := @ZSTD_fillDoubleHashTable;
  ZSTD_ForceLink[304] := @ZSTD_compressBlock_fast;
  ZSTD_ForceLink[305] := @ZSTD_compressBlock_fast_dictMatchState;
  ZSTD_ForceLink[306] := @ZSTD_compressBlock_fast_extDict;
  ZSTD_ForceLink[307] := @ZSTD_fillHashTable;
  ZSTD_ForceLink[308] := @ZSTD_compressBlock_btlazy2;
  ZSTD_ForceLink[309] := @ZSTD_compressBlock_btlazy2_dictMatchState;
  ZSTD_ForceLink[310] := @ZSTD_compressBlock_btlazy2_extDict;
  ZSTD_ForceLink[311] := @ZSTD_compressBlock_greedy;
  ZSTD_ForceLink[312] := @ZSTD_compressBlock_greedy_dedicatedDictSearch;
  ZSTD_ForceLink[313] := @ZSTD_compressBlock_greedy_dedicatedDictSearch_row;
  ZSTD_ForceLink[314] := @ZSTD_compressBlock_greedy_dictMatchState;
  ZSTD_ForceLink[315] := @ZSTD_compressBlock_greedy_dictMatchState_row;
  ZSTD_ForceLink[316] := @ZSTD_compressBlock_greedy_extDict;
  ZSTD_ForceLink[317] := @ZSTD_compressBlock_greedy_extDict_row;
  ZSTD_ForceLink[318] := @ZSTD_compressBlock_greedy_row;
  ZSTD_ForceLink[319] := @ZSTD_compressBlock_lazy;
  ZSTD_ForceLink[320] := @ZSTD_compressBlock_lazy2;
  ZSTD_ForceLink[321] := @ZSTD_compressBlock_lazy2_dedicatedDictSearch;
  ZSTD_ForceLink[322] := @ZSTD_compressBlock_lazy2_dedicatedDictSearch_row;
  ZSTD_ForceLink[323] := @ZSTD_compressBlock_lazy2_dictMatchState;
  ZSTD_ForceLink[324] := @ZSTD_compressBlock_lazy2_dictMatchState_row;
  ZSTD_ForceLink[325] := @ZSTD_compressBlock_lazy2_extDict;
  ZSTD_ForceLink[326] := @ZSTD_compressBlock_lazy2_extDict_row;
  ZSTD_ForceLink[327] := @ZSTD_compressBlock_lazy2_row;
  ZSTD_ForceLink[328] := @ZSTD_compressBlock_lazy_dedicatedDictSearch;
  ZSTD_ForceLink[329] := @ZSTD_compressBlock_lazy_dedicatedDictSearch_row;
  ZSTD_ForceLink[330] := @ZSTD_compressBlock_lazy_dictMatchState;
  ZSTD_ForceLink[331] := @ZSTD_compressBlock_lazy_dictMatchState_row;
  ZSTD_ForceLink[332] := @ZSTD_compressBlock_lazy_extDict;
  ZSTD_ForceLink[333] := @ZSTD_compressBlock_lazy_extDict_row;
  ZSTD_ForceLink[334] := @ZSTD_compressBlock_lazy_row;
  ZSTD_ForceLink[335] := @ZSTD_dedicatedDictSearch_lazy_loadDictionary;
  ZSTD_ForceLink[336] := @ZSTD_insertAndFindFirstIndex;
  ZSTD_ForceLink[337] := @ZSTD_row_update;
  ZSTD_ForceLink[338] := @ZSTD_ldm_adjustParameters;
  ZSTD_ForceLink[339] := @ZSTD_ldm_blockCompress;
  ZSTD_ForceLink[340] := @ZSTD_ldm_fillHashTable;
  ZSTD_ForceLink[341] := @ZSTD_ldm_gear_feed;
  ZSTD_ForceLink[342] := @ZSTD_ldm_gear_reset;
  ZSTD_ForceLink[343] := @ZSTD_ldm_generateSequences;
  ZSTD_ForceLink[344] := @ZSTD_ldm_getMaxNbSeq;
  ZSTD_ForceLink[345] := @ZSTD_ldm_getTableSize;
  ZSTD_ForceLink[346] := @ZSTD_ldm_skipRawSeqStoreBytes;
  ZSTD_ForceLink[347] := @ZSTD_ldm_skipSequences;
  ZSTD_ForceLink[348] := @ZSTD_compressBlock_btopt;
  ZSTD_ForceLink[349] := @ZSTD_compressBlock_btopt_dictMatchState;
  ZSTD_ForceLink[350] := @ZSTD_compressBlock_btopt_extDict;
  ZSTD_ForceLink[351] := @ZSTD_compressBlock_btultra;
  ZSTD_ForceLink[352] := @ZSTD_compressBlock_btultra2;
  ZSTD_ForceLink[353] := @ZSTD_compressBlock_btultra_dictMatchState;
  ZSTD_ForceLink[354] := @ZSTD_compressBlock_btultra_extDict;
  ZSTD_ForceLink[355] := @ZSTD_updateTree;
  ZSTD_ForceLink[356] := @ZSTD_splitBlock;

end.
