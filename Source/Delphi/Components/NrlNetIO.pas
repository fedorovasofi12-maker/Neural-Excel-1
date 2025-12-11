unit NrlNetIO;

interface

uses
  SysUtils, Classes, Types;

const
  TAG_EOF = 0;
  Signature: array[1..4] of AnsiChar = AnsiString('NRLX');

type
  TDataValueType = (dvtInt8, dvtInt16, dvtInt32, dvtExtended,
    dvtString, dvtFalse, dvtTrue, dvtBinary, dvtLString,
    dvtSingle, dvtCurrency, dvtDate, dvtWString,
    dvtInt64, dvtUTF8String, dvtDouble);

  TTaggedWriter = class;
  TTaggedReader = class;

  TWriterProc = procedure(Writer: TTaggedWriter) of object;
  TReaderProc = procedure(Reader: TTaggedReader) of object;

  TTaggedIO = class(TObject)
  private
    FStream: TStream;
    FBuffer: Pointer;
    FBufSize: Integer;
    FBufPos: Integer;
    FBufEnd: Integer;
  public
    constructor Create(Stream: TStream; BufSize: Integer); virtual;
    destructor Destroy; override;
  end;

  TTaggedWriter = class(TTaggedIO)
  private
    function GetPosition: Longint;
    procedure SetPosition(Value: Longint);
    procedure Write(const Buf; Count: Longint);
    procedure WriteBuffer;
    procedure WriteMinStr(Tag: Word; Value: UTF8String);
    procedure WriteValue(Value: TDataValueType);
    procedure WriteTag(Tag: Word);
  public
    destructor Destroy; override;
    procedure WriteSignature;
    procedure WriteBoolean(Tag: Word; Value: Boolean);
    procedure WriteChar(Tag: Word; Value: Char);
    procedure WriteWideChar(Tag: Word; Value: WideChar);
    procedure WriteFloat(Tag: Word; Value: Extended);
    procedure WriteSingle(Tag: Word; Value: Single);
    procedure WriteDouble(Tag: Word; Value: Double);
    procedure WriteCurrency(Tag: Word; Value: Currency);
    procedure WriteDate(Tag: Word; Value: TDateTime);
    procedure WriteInteger(Tag: Word; Value: Longint); overload;
    procedure WriteInteger(Tag: Word; Value: Int64); overload;
    procedure WriteStr(Tag: Word; Value: AnsiString);
    procedure WriteUTF8Str(Tag: Word; Value: string);
    procedure WriteString(Tag: Word; Value: UnicodeString);
    procedure WriteWideString(Tag: Word; Value: UnicodeString);
    procedure WriteBinary(Tag: Word; WriteData: TWriterProc);
    procedure WriteEof;
    property Position: Longint read GetPosition write SetPosition;
  end;

  TTaggedReader = class(TTaggedIO)
  private
    FCurrentTag: Word;
    function GetPosition: Longint;
    procedure SetPosition(Value: Longint);
    procedure Read(var Buf; Count: Longint);
    procedure ReadBuffer;
    function ReadValue: TDataValueType;
    procedure SkipBytes(Count: Integer);
    function NextValue: TDataValueType;
    procedure CheckValue(Value: TDataValueType);
  public
    constructor Create(Stream: TStream; BufSize: Integer); override;
    destructor Destroy; override;
    function NextTag: Word;
    function CurrentTag: Word;
    procedure ReadSignature;
    function ReadBoolean: Boolean;
    function ReadChar: Char;
    function ReadWideChar: WideChar;
    function ReadFloat: Extended;
    function ReadSingle: Single;
    function ReadDouble: Double;
    function ReadCurrency: Currency;
    function ReadDate: TDateTime;
    function ReadInteger: Longint;
    function ReadInt64: Int64;
    function ReadStr: string;
    function ReadString: string;
    function ReadWideString: WideString;
    procedure ReadBinary(ReadData: TReaderProc);
    property Position: Longint read GetPosition write SetPosition;
    procedure SkipValue;
  end;

  TXMLWriter = class;
  TXMLWriterProc = procedure(Writer: TXMLWriter) of object;

  TXMLWriter = class
  private
    FBuilder: TStringBuilder;
    FHeaderExists: Boolean;
    FTagEnd: string;
    FLevel: Integer;
    FGenerateFormattedXML: Boolean;
    procedure PutTag(TagName: String; IsOwner: Boolean = False);
    procedure PutTagEnd;
  public
    constructor Create(AGenerateFormattedXML: Boolean = True; ALevel: Integer = 1);
    destructor Destroy; override;
    procedure WriteHeader;
    procedure WriteBoolean(TagName: string; Value: Boolean);
    procedure WriteChar(TagName: string; Value: Char);
    procedure WriteWideChar(TagName: string; Value: WideChar);
    procedure WriteSingle(TagName: string; Value: Single);
    procedure WriteDouble(TagName: string; Value: Double);
    procedure WriteCurrency(TagName: string; Value: Currency);
    procedure WriteDate(TagName: string; Value: TDateTime);
    procedure WriteInteger(TagName: string; Value: Longint); overload;
    procedure WriteInteger(TagName: string; Value: Int64); overload;
    procedure WriteStr(TagName: string; Value: AnsiString);
    procedure WriteUTF8Str(TagName: string; Value: string);
    procedure WriteString(TagName: string; Value: UnicodeString);
    procedure WriteWideString(TagName: string; Value: UnicodeString);
    procedure WriteChild(TagName: string; WriteData: TXMLWriterProc);
    function ContentToString: string;
  end;


implementation

resourcestring
  STypeMismatchError = 'Type mismatch error!';
  SInvalidValue = 'Invalid value!';
  SReadError = 'Buffer reading error!';
  SInvalidSignatureError = 'Invalid signature!';

{ TTaggedIO }

constructor TTaggedIO.Create(Stream: TStream; BufSize: Integer);
begin
  FStream := Stream;
  GetMem(FBuffer, BufSize);
  FBufSize := BufSize;
end;

destructor TTaggedIO.Destroy;
begin
  if FBuffer <> nil then FreeMem(FBuffer, FBufSize);
  inherited;
end;

{ TTaggedWriter }

destructor TTaggedWriter.Destroy;
begin
  WriteBuffer;
  inherited Destroy;
end;

function TTaggedWriter.GetPosition: Longint;
begin
  Result := FStream.Position + FBufPos;
end;

procedure TTaggedWriter.SetPosition(Value: Integer);
var
  StreamPosition: Longint;
begin
  StreamPosition := FStream.Position;
  { Only flush the buffer if the repostion is outside the buffer range }
  if (Value < StreamPosition) or (Value > StreamPosition + FBufPos) then
  begin
    WriteBuffer;
    FStream.Position := Value;
  end
  else
    FBufPos := Value - StreamPosition;
end;

procedure TTaggedWriter.Write(const Buf; Count: Integer);
var
  LShouldWrite: Longint;
  BufOffset: LongInt;
begin
  BufOffset := 0;
  while Count > 0 do
  begin
    LShouldWrite := FBufSize - FBufPos;
    if LShouldWrite = 0 then
    begin
      WriteBuffer;
      LShouldWrite := FBufSize;
    end;

    if LShouldWrite >= Count then
      LShouldWrite := Count;

    Move(Pointer(PByte(@Buf) + BufOffset)^, Pointer(PByte(FBuffer) + FBufPos)^, LShouldWrite);
    Inc(FBufPos, LShouldWrite);
    Inc(BufOffset, LShouldWrite);

    Dec(Count, LShouldWrite);
  end;
  WriteBuffer;
end;

procedure TTaggedWriter.WriteBinary(Tag: Word; WriteData: TWriterProc);
var
  Stream: TMemoryStream;
  Count: Longint;
  SubWriter: TTaggedWriter;
begin
  Stream := TMemoryStream.Create;
  SubWriter := TTaggedWriter.Create(Stream, 1024);
  try
    WriteData(SubWriter);
    WriteTag(Tag);
    WriteValue(dvtBinary);
    Count := Stream.Size;
    Write(Count, SizeOf(Count));
    Write(Stream.Memory^, Count);
  finally
    SubWriter.Free;
    Stream.Free;
  end;
end;

procedure TTaggedWriter.WriteBoolean(Tag: Word; Value: Boolean);
begin
  WriteTag(Tag);
  if Value then
    WriteValue(dvtTrue)
  else
    WriteValue(dvtFalse);
end;

procedure TTaggedWriter.WriteBuffer;
begin
  FStream.WriteBuffer(FBuffer^, FBufPos);
  FBufPos := 0;
end;

procedure TTaggedWriter.WriteChar(Tag: Word; Value: Char);
begin
  WriteString(Tag, Value);
end;

procedure TTaggedWriter.WriteCurrency(Tag: Word; Value: Currency);
begin
  WriteTag(Tag);
  WriteValue(dvtCurrency);
  Write(Value, SizeOf(Currency));
end;

procedure TTaggedWriter.WriteDate(Tag: Word; Value: TDateTime);
begin
  WriteTag(Tag);
  WriteValue(dvtDate);
  Write(Value, SizeOf(TDateTime));
end;

procedure TTaggedWriter.WriteDouble(Tag: Word; Value: Double);
begin
  WriteTag(Tag);
  WriteValue(dvtDouble);
  Write(Value, SizeOf(Double));
end;

procedure TTaggedWriter.WriteEof;
begin
  WriteTag(TAG_EOF);
end;

procedure TTaggedWriter.WriteFloat(Tag: Word; Value: Extended);
{$IFDEF CPUX86}
begin
  WriteTag(Tag);
  WriteValue(dvtExtended);
  Write(Value, SizeOf(Extended));
end;
{$ELSE}
var
  E: TExtended80Rec;
begin
  WriteTag(Tag);
  WriteValue(dvtExtended);
  E := TExtended80Rec(Value);
  Write(E, SizeOf(E));
end;
{$ENDIF}

procedure TTaggedWriter.WriteInteger(Tag: Word; Value: Int64);
begin
  if (Value >= Low(Integer)) and (Value <= High(Integer)) then
    WriteInteger(Tag, Longint(Value))
  else
  begin
    WriteTag(Tag);
    WriteValue(dvtInt64);
    Write(Value, Sizeof(Int64));
  end;
end;

procedure TTaggedWriter.WriteInteger(Tag: Word; Value: LongInt);
begin
  WriteTag(Tag);
  if (Value >= Low(ShortInt)) and (Value <= High(ShortInt)) then
  begin
    WriteValue(dvtInt8);
    Write(Value, SizeOf(Shortint));
  end else
  if (Value >= Low(SmallInt)) and (Value <= High(SmallInt)) then
  begin
    WriteValue(dvtInt16);
    Write(Value, SizeOf(Smallint));
  end
  else
  begin
    WriteValue(dvtInt32);
    Write(Value, SizeOf(Integer));
  end;
end;

procedure TTaggedWriter.WriteMinStr(Tag: Word; Value: UTF8String);
var
  L: Integer;
  Utf8Str: Boolean;
begin
  WriteTag(Tag);
  Utf8Str := False;
  for L := 1 to Length(Value) do
    if Value[L] > #127 then
    begin
      Utf8Str := True;
      Break;
    end;

  L := Length(Value);
  if Utf8Str then
  begin
    WriteValue(dvtUtf8String);
    Write(L, SizeOf(Integer));
    Write(Pointer(Value)^, L);
  end
  else
  begin
    if L <= 255 then
    begin
      WriteValue(dvtString);
      Write(L, SizeOf(Byte));
    end else
    begin
      WriteValue(dvtLString);
      Write(L, SizeOf(Integer));
    end;
    Write(Pointer(Value)^, L);
  end;
end;

procedure TTaggedWriter.WriteSignature;
begin
  Write(Signature, SizeOf(Signature));
end;

procedure TTaggedWriter.WriteSingle(Tag: Word; Value: Single);
begin
  WriteTag(Tag);
  WriteValue(dvtSingle);
  Write(Value, SizeOf(Single));
end;

procedure TTaggedWriter.WriteStr(Tag: Word; Value: AnsiString);
var
  L: Integer;
begin
  WriteTag(Tag);
  L := Length(Value);
  if L > 255 then L := 255;
  Write(L, SizeOf(Byte));
  Write(Value[1], L);
end;

procedure TTaggedWriter.WriteString(Tag: Word; Value: UnicodeString);
var
  L: Integer;
  Utf8Str: UTF8String;
begin
  Utf8Str := UTF8String(Value);
  if Length(Utf8Str) < (Length(Value) * SizeOf(WideChar)) then
    WriteMinStr(Tag, Utf8Str)
  else
  begin
    WriteTag(Tag);
    WriteValue(dvtWString);
    L := Length(Value);
    Write(L, SizeOf(Integer));
    Write(Pointer(Value)^, L * 2);
  end;
end;

procedure TTaggedWriter.WriteTag(Tag: Word);
begin
  Write(Tag, SizeOf(Word));
end;

procedure TTaggedWriter.WriteUTF8Str(Tag: Word; Value: string);
var
  U: UTF8String;
  L: Integer;
begin
  WriteTag(Tag);
  U := UTF8String(Value);
  L := Length(U);
  if L > 255 then L := 255;
  Write(L, SizeOf(Byte));
  Write(U[1], L);
end;

procedure TTaggedWriter.WriteValue(Value: TDataValueType);
begin
  Write(Value, SizeOf(Value));
end;

procedure TTaggedWriter.WriteWideChar(Tag: Word; Value: WideChar);
begin
  WriteWideString(Tag, Value);
end;

procedure TTaggedWriter.WriteWideString(Tag: Word; Value: UnicodeString);
begin
  WriteString(Tag, Value);
end;

{ TTaggedReader }

procedure ReadError(Ident: String);
begin
  raise EReadError.Create(Ident);
end;

procedure TTaggedReader.CheckValue(Value: TDataValueType);
begin
  if ReadValue <> Value then
  begin
    Dec(FBufPos);
    SkipValue;
    ReadError(STypeMismatchError);
  end;
end;

constructor TTaggedReader.Create(Stream: TStream; BufSize: Integer);
begin
  inherited Create(Stream, BufSize);
  FCurrentTag := TAG_EOF;
end;

function TTaggedReader.CurrentTag: Word;
begin
  Result := FCurrentTag;
end;

destructor TTaggedReader.Destroy;
begin
  FStream.Seek(Integer(FBufPos) - Integer(FBufEnd), 1);
  inherited;
end;

function TTaggedReader.GetPosition: Longint;
begin
  Result := FStream.Position - (FBufEnd - FBufPos);
end;

function TTaggedReader.NextTag: Word;
begin
  Read(Result, SizeOf(Result));
  FCurrentTag := Result;
end;

function TTaggedReader.NextValue: TDataValueType;
begin
  Result := ReadValue;
  Dec(FBufPos);
end;

procedure TTaggedReader.Read(var Buf; Count: Integer);
var
  LShouldRead: Longint;
  BufOffset: LongInt;
begin
  BufOffset := 0;
  while Count > 0 do
  begin
    LShouldRead := FBufEnd - FBufPos;
    if LShouldRead = 0 then
    begin
      ReadBuffer;
      LShouldRead := FBufEnd;
    end;

    if (Count <= LShouldRead) then
      LShouldRead := Count;

    Move(Pointer(PByte(FBuffer) + FBufPos)^, Pointer(PByte(@Buf) + BufOffset)^, LShouldRead);
    Inc(FBufPos, LShouldRead);
    Inc(BufOffset, LShouldRead);

    Dec(Count, LShouldRead);
  end;
end;

procedure TTaggedReader.ReadBinary(ReadData: TReaderProc);
var
  Stream: TMemoryStream;
  StreamSize: Longint;
  SubReader: TTaggedReader;
begin
  CheckValue(dvtBinary);
  Stream := TMemoryStream.Create;
  try
    Read(StreamSize, SizeOf(StreamSize));
    Stream.Size := StreamSize;
    Read(Stream.Memory^, StreamSize);
    SubReader := TTaggedReader.Create(Stream, 1024);
    try
      ReadData(SubReader);
    finally
      SubReader.Free;
    end;
  finally
    Stream.Free;
  end;
end;

function TTaggedReader.ReadBoolean: Boolean;
var
  Value: TDataValueType;
begin
  Value := ReadValue;
  if Value in [dvtTrue, dvtFalse] then
    Result := Value = dvtTrue
  else
  begin
    ReadError(SInvalidValue);
    Result := False;
  end;
end;

procedure TTaggedReader.ReadBuffer;
begin
  FBufEnd := FStream.Read(FBuffer^, FBufSize);
  if FBufEnd = 0 then ReadError(SReadError);
  FBufPos := 0;
end;

function TTaggedReader.ReadChar: Char;
var
  Temp: string;
begin
  Temp := ReadString;
  if Length(Temp) > 1 then
    ReadError(SInvalidValue);
  Result := Temp[1];
end;


function TTaggedReader.ReadCurrency: Currency;
begin
  if ReadValue = dvtCurrency then
    Read(Result, SizeOf(Result))
  else
  begin
    Dec(FBufPos);
    Result := ReadInt64;
  end;
end;

function TTaggedReader.ReadDate: TDateTime;
begin
  if ReadValue = dvtDate then
    Read(Result, SizeOf(Result))
  else
  begin
    Dec(FBufPos);
    Result := ReadInt64;
  end;
end;

function TTaggedReader.ReadDouble: Double;
begin
  if ReadValue = dvtDouble then
    Read(Result, SizeOf(Result))
  else
  begin
    Dec(FBufPos);
    Result := ReadInt64;
  end;
end;

function TTaggedReader.ReadFloat: Extended;
{$IFDEF CPUX86}
begin
  if ReadValue = dvtExtended then
    Read(Result, SizeOf(Result))
  else
  begin
    Dec(FBufPos);
    Result := ReadDouble;
  end;
end;
{$ELSE}
var
  E: TExtended80Rec;
begin
  if ReadValue = dvtExtended then
  begin
    Read(E, SizeOf(E));
    Result := Extended(E);
  end
  else
  begin
    Dec(FBufPos);
    Result := ReadDouble;
  end;
end;
{$ENDIF}


function TTaggedReader.ReadInt64: Int64;
begin
  if NextValue = dvtInt64 then
  begin
    ReadValue;
    Read(Result, SizeOf(Result));
  end
  else
    Result := ReadInteger;
end;

function TTaggedReader.ReadInteger: Longint;
var
  S: Shortint;
  I: Smallint;
begin
  case ReadValue of
    dvtInt8:
      begin
        Read(S, SizeOf(S));
        Result := S;
      end;
    dvtInt16:
      begin
        Read(I, SizeOf(I));
        Result := I;
      end;
    dvtInt32:
      Read(Result, SizeOf(Result));
  else
    ReadError(SInvalidValue);
  end;
end;


procedure TTaggedReader.ReadSignature;
var
  xSignature: Longint;
begin
  Read(xSignature, SizeOf(xSignature));
  if xSignature <> Longint(Signature) then ReadError(SInvalidSignatureError);
end;

function TTaggedReader.ReadSingle: Single;
begin
  if ReadValue = dvtSingle then Read(Result, SizeOf(Result)) else
  begin
    Dec(FBufPos);
    Result := ReadInt64;
  end;
end;

function TTaggedReader.ReadStr: string;
var
  L: Byte;
  B: TBytes;
begin
  Read(L, SizeOf(Byte));
  SetLength(B, L);
  Read(B[0], L);
  Result := TEncoding.UTF8.GetString(B);
end;


function TTaggedReader.ReadString: string;
var
  L: Integer;
  LResult: TBytes;
begin
  if NextValue in [dvtWString, dvtUTF8String] then
    Result := ReadWideString
  else
  begin
    L := 0;
    case ReadValue of
      dvtString:
        Read(L, SizeOf(Byte));
      dvtLString:
        Read(L, SizeOf(Integer));
    else
      ReadError(SInvalidValue);
    end;
    SetLength(LResult, L);
    Read(LResult[0], L);
    Result := TEncoding.Default.GetString(LResult);
  end;
end;

function TTaggedReader.ReadValue: TDataValueType;
begin
  Read(Result, SizeOf(Result));
end;

function TTaggedReader.ReadWideChar: WideChar;
var
  Temp: WideString;
begin
  Temp := ReadWideString;
  if Length(Temp) > 1 then
    ReadError(SInvalidValue);
  Result := Temp[1];
end;

function TTaggedReader.ReadWideString: WideString;
var
  L: Integer;
  Temp: TBytes;
begin
  if NextValue in [dvtString, dvtLString] then
    Result := ReadString
  else
  begin
    case ReadValue of
      dvtWString:
        begin
          Read(L, SizeOf(Integer));
          SetLength(Temp, L * 2);
          Read(Temp[0], L * 2);
          Result := TEncoding.Unicode.GetString(Temp);
        end;
      dvtUTF8String:
        begin
          Read(L, SizeOf(Integer));
          SetLength(Temp, L);
          Read(Temp[0], L);
          Result := TEncoding.UTF8.GetString(Temp);
        end;
    else
      ReadError(SInvalidValue);
    end;
  end;
end;


procedure TTaggedReader.SetPosition(Value: Integer);
begin
  FStream.Position := Value;
  FBufPos := 0;
  FBufEnd := 0;
end;

procedure TTaggedReader.SkipBytes(Count: Integer);
var
  Bytes: array[0..255] of Char;
begin
  while Count > 0 do
    if Count > SizeOf(Bytes) then
    begin
      Read(Bytes, SizeOf(Bytes));
      Dec(Count, SizeOf(Bytes));
    end
    else
    begin
      Read(Bytes, Count);
      Count := 0;
    end;
end;

procedure TTaggedReader.SkipValue;

  procedure SkipBinary(BytesPerUnit: Integer);
  var
    Count: Longint;
  begin
    Read(Count, SizeOf(Count));
    SkipBytes(Count * BytesPerUnit);
  end;

begin
  case ReadValue of
    dvtInt8: SkipBytes(SizeOf(Byte));
    dvtInt16: SkipBytes(SizeOf(Word));
    dvtInt32: SkipBytes(SizeOf(LongInt));
{$IFDEF CPUX86}
    dvtExtended: SkipBytes(SizeOf(Extended));
{$ELSE}
    dvtExtended: SkipBytes(SizeOf(TExtended80Rec));
{$ENDIF}
    dvtString: ReadStr;
    dvtFalse, dvtTrue: ;
    dvtBinary: SkipBinary(1);
    dvtLString: SkipBinary(1);
    dvtSingle: SkipBytes(Sizeof(Single));
    dvtCurrency: SkipBytes(SizeOf(Currency));
    dvtDate: SkipBytes(Sizeof(TDateTime));
    dvtWString: SkipBinary(Sizeof(WideChar));
    dvtInt64: SkipBytes(Sizeof(Int64));
    dvtUTF8String: SkipBinary(1);
    dvtDouble: SkipBytes(SizeOf(Double));
  end;
end;

function DupChar(C: Char; Count: Integer): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Count do
    Result := Result + C;
end;

function DupStr(const Str: string; Count: Integer): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Count do
    Result := Result + Str;
end;

function IIF(AExpression: Boolean; IfTrue, IfFalse: Variant): Variant; overload;
begin
  if AExpression then
    Result := IfTrue
  else
    Result := IfFalse;
end;

function IIF(AExpression: Boolean; const IfTrue, IfFalse: string): string; overload;
begin
  if AExpression then
    Result := IfTrue
  else
    Result := IfFalse;
end;

var
  TAB: string;
  CR: string;

{ TXMLWriter }

constructor TXMLWriter.Create(AGenerateFormattedXML: Boolean; ALevel: Integer);
begin
  FGenerateFormattedXML := AGenerateFormattedXML;
  FHeaderExists := False;
  FTagEnd := '';
  FLevel := ALevel;
  TAB := IIF(FGenerateFormattedXML, #9, '');
  CR := IIF(FGenerateFormattedXML, #13#10, '');
  FormatSettings.DecimalSeparator := '.';
  FBuilder := TStringBuilder.Create;
end;

destructor TXMLWriter.Destroy;
begin
  FreeAndNil(FBuilder);
  inherited;
end;

procedure TXMLWriter.PutTag(TagName: String; IsOwner: Boolean);
var
  xIndent: string;
  xFullTagName: string;
begin
  xIndent := CR + DupStr(TAB, FLevel);
  xFullTagName := xIndent + IIF(IsOwner, '<' + TagName + '>', '<' + TagName + ' value="');
  FBuilder.Append(xFullTagName);
  FTagEnd := IIF(IsOwner, xIndent + '</' + TagName + '>', '"/>');
end;

procedure TXMLWriter.PutTagEnd;
begin
  FBuilder.Append(FTagEnd);
end;

function TXMLWriter.ContentToString: string;
begin
  Result := FBuilder.ToString;
end;

procedure TXMLWriter.WriteBoolean(TagName: string; Value: Boolean);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteChar(TagName: string; Value: Char);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteChild(TagName: string; WriteData: TXMLWriterProc);
var
  SubWriter: TXMLWriter;
begin
  SubWriter := TXMLWriter.Create(FGenerateFormattedXML, FLevel + 1);
  try
    PutTag(TagName, True);
    WriteData(SubWriter);
    FBuilder.Append(SubWriter.ContentToString);
    PutTagEnd;
  finally
    SubWriter.Free;
  end;
end;

procedure TXMLWriter.WriteCurrency(TagName: string; Value: Currency);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteDate(TagName: string; Value: TDateTime);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteDouble(TagName: string; Value: Double);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteHeader;
begin
  if FHeaderExists then
    Exit;
  FBuilder.Insert(0, '<?xml version="1.0" encoding="utf-8"?>');
  FHeaderExists := True;
end;

procedure TXMLWriter.WriteInteger(TagName: string; Value: Integer);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteInteger(TagName: string; Value: Int64);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteSingle(TagName: string; Value: Single);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteStr(TagName: string; Value: AnsiString);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteString(TagName: string; Value: UnicodeString);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteUTF8Str(TagName, Value: string);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteWideChar(TagName: string; Value: WideChar);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

procedure TXMLWriter.WriteWideString(TagName: string; Value: UnicodeString);
begin
  PutTag(TagName);
  FBuilder.Append(Value);
  PutTagEnd;
end;

end.
