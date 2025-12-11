unit NrlNetDataManagement;

interface

uses
  SysUtils, Classes, Types, NrlNetBase, NrlNetIO, Tags;

resourcestring
  SFieldNotFoundError = 'Field not found!';

type

 { TNNFieldDef class }

  TNNFieldKind = (fkInput, fkOutput, fkUseless);
  TNormType = (ntNone, ntLinear, ntSigmoid);
  TDataType = (dtNumber, dtBoolean, dtString);

  TNNFieldDef = class(TCollectionItem)
  private
    FAlpha: Double;
    FMaxValue: Double;
    FMinValue: Double;
    FFieldName: String;
    FFieldKind: TNNFieldKind;
    FNeuron: TNeuron;
    FNormType: TNormType;
    FDataType: TDataType;
    procedure SetAlpha(const Value: Double);
    procedure SetMaxValue(const Value: Double);
    procedure SetMinValue(const Value: Double);
    function GetFieldValue: Variant;
    function ValueToLinearNorm(Value: Double): Double;
    function ValueToSigmoidNorm(Value: Double): Double;
    function LinearNormToValue(Value: Double): Double;
    function SigmoidNormToValue(Value: Double): Double;
    procedure SetNormType(const Value: TNormType);
    procedure SetFieldValue(Value: Variant);
    procedure SetFieldKind(Value: TNNFieldKind);
    procedure SetFieldName(Value: String);
    procedure SetDataType(const Value: TDataType);
  public
    property FieldValue: Variant read GetFieldValue write SetFieldValue;
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    procedure SaveToWriter(Writer: TTaggedWriter);
    procedure LoadFromReader(Reader: TTaggedReader);
    procedure SaveToXMLWriter(Writer: TXMLWriter);
  published
    property FieldKind: TNNFieldKind read FFieldKind write SetFieldKind;
    property FieldName: String read FFieldName write SetFieldName;
    property Alpha: Double read FAlpha write SetAlpha;
    property MaxValue: Double read FMaxValue write SetMaxValue;
    property MinValue: Double read FMinValue write SetMinValue;
    property NormType: TNormType read FNormType write SetNormType;
    property DataType: TDataType read FDataType write SetDataType;
  end;

  { TNNFieldDefs class }

  TNNFieldDefs = class(TOwnedCollection)
  private type
    TNNFieldDefEnumerator = class
    strict private
      FIndex: Integer;
      FCollection: TNNFieldDefs;
    public
      constructor Create(ACollection: TNNFieldDefs);
      function GetCurrent: TNNFieldDef;
      function MoveNext: Boolean;
      property Current: TNNFieldDef read GetCurrent;
    end;
  private
    function GetFieldValues(AFieldName: String): Variant;
    procedure SetFieldValues(AFieldName: String; const Value: Variant);
    function GetField(Index: Integer): TNNFieldDef;
    procedure SetField(Index: Integer; Value: TNNFieldDef);
  public
    property Items[Index: Integer]: TNNFieldDef read GetField write SetField; default;
    property FieldValues[AFieldName: String]: Variant read GetFieldValues
      write SetFieldValues;
    constructor Create(AOwner: TPersistent);
    function FieldByName(AFieldName: String): TNNFieldDef;
    function GetEnumerator: TNNFieldDefEnumerator; reintroduce;
  end;

  { TDataBridge class }

  TDataBridge = class(TNeuralNetworkControl)
  private
    FFieldDefs: TNNFieldDefs;
    function GetFieldValues(AFieldName: String): Variant;
    procedure SetFieldValues(AFieldName: String; const Value: Variant);
    function GetInputCount: Integer;
    function GetOutputCount: Integer;
    procedure SetFieldDefs(const Value: TNNFieldDefs);
  protected
    function SaveConfig: Boolean; override;
    procedure SaveToWriter(Writer: TTaggedWriter); override;
    procedure LoadFromReader(Reader: TTaggedReader); override;
    procedure SaveToXMLWriter(Writer: TXMLWriter); override;
  public
    property FieldValues[AFieldName: String]: Variant read GetFieldValues
      write SetFieldValues;
    property InputCount: Integer read GetInputCount;
    property OutputCount: Integer read GetOutputCount;
    function FieldByName(AFieldName: String): TNNFieldDef;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Connect;
    procedure SaveToStream(Stream: TStream); override;
    procedure LoadFromStream(Stream: TStream); override;
    function ExportToXML(ExportWithHeader: Boolean = False): String; override;
  published
    property FieldDefs: TNNFieldDefs read FFieldDefs write SetFieldDefs;
  end;

implementation

{ TNNFieldDef }

procedure TNNFieldDef.Assign(Source: TPersistent);
begin
  if Source is TNNFieldDef then
  begin
    FAlpha := TNNFieldDef(Source).FAlpha;
    FMaxValue := TNNFieldDef(Source).FMaxValue;
    FMinValue := TNNFieldDef(Source).FMinValue;
    FNormType := TNNFieldDef(Source).FNormType;
    FDataType := TNNFieldDef(Source).FDataType;
    FFieldKind := TNNFieldDef(Source).FFieldKind;
    FFieldName := TNNFieldDef(Source).FFieldName;
    FNeuron := TNNFieldDef(Source).FNeuron;
  end else inherited Assign(Source);
end;

constructor TNNFieldDef.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FAlpha := DEFAULT_ALPHA;
  FMaxValue := 1;
  FMinValue := 0;
  FNormType := ntNone;
  FDataType := dtNumber;
  FFieldKind := fkUseless;
  FFieldName := 'NNField' + IntToStr(ID);
  FNeuron := nil;
end;

function TNNFieldDef.GetFieldValue: Variant;
var
  xFieldValue: Double;
begin
  if FNeuron <> nil then
    xFieldValue := FNeuron.Axon
  else
    xFieldValue := 0;
  case FNormType of
    ntNone: Result := xFieldValue;
    ntLinear: Result := LinearNormToValue(xFieldValue);
    ntSigmoid: Result := SigmoidNormToValue(xFieldValue);
  end;
end;

function TNNFieldDef.LinearNormToValue(Value: Double): Double;
begin
  Result := Value * (FMaxValue - FMinValue) + FMinValue;
end;

procedure TNNFieldDef.LoadFromReader(Reader: TTaggedReader);
begin
  while Reader.NextTag <> TAG_EOF do
    case Reader.CurrentTag of
      FIELD_ALPHA_TAG:
        FAlpha := Reader.ReadDouble;
      FIELD_MAX_VALUE_TAG:
        FMaxValue := Reader.ReadDouble;
      FIELD_MIN_VALUE_TAG:
        FMinValue := Reader.ReadDouble;
      FIELD_FIELD_NAME_TAG:
        FFieldName := Reader.ReadString;
      FIELD_KIND_TAG:
        FFieldKind := TNNFieldKind(Reader.ReadInteger);
      FIELD_NORM_TYPE_TAG:
        FNormType := TNormType(Reader.ReadInteger);
      FIELD_DATA_TYPE_TAG:
        FDataType := TDataType(Reader.ReadInteger);
    else
      Reader.SkipValue;
    end;
end;

procedure TNNFieldDef.SaveToWriter(Writer: TTaggedWriter);
begin
  Writer.WriteDouble(FIELD_ALPHA_TAG, FAlpha);
  Writer.WriteDouble(FIELD_MAX_VALUE_TAG, FMaxValue);
  Writer.WriteDouble(FIELD_MIN_VALUE_TAG, FMinValue);
  Writer.WriteString(FIELD_FIELD_NAME_TAG, FFieldName);
  Writer.WriteInteger(FIELD_KIND_TAG, Ord(FFieldKind));
  Writer.WriteInteger(FIELD_NORM_TYPE_TAG, Ord(FNormType));
  Writer.WriteInteger(FIELD_DATA_TYPE_TAG, Ord(FDataType));
  Writer.WriteEof;
end;

procedure TNNFieldDef.SaveToXMLWriter(Writer: TXMLWriter);
begin
  Writer.WriteDouble(FIELD_ALPHA_XML_TAG, FAlpha);
  Writer.WriteDouble(FIELD_MAX_VALUE_XML_TAG, FMaxValue);
  Writer.WriteDouble(FIELD_MIN_VALUE_XML_TAG, FMinValue);
  Writer.WriteString(FIELD_FIELD_NAME_XML_TAG, FFieldName);
  Writer.WriteInteger(FIELD_KIND_XML_TAG, Ord(FFieldKind));
  Writer.WriteInteger(FIELD_NORM_TYPE_XML_TAG, Ord(FNormType));
  Writer.WriteInteger(FIELD_DATA_TYPE_XML_TAG, Ord(FDataType));
end;

procedure TNNFieldDef.SetAlpha(const Value: Double);
begin
  FAlpha := Value;
end;

procedure TNNFieldDef.SetDataType(const Value: TDataType);
begin
  FDataType := Value;
end;

procedure TNNFieldDef.SetFieldKind(Value: TNNFieldKind);
begin
  FFieldKind := Value;
end;

procedure TNNFieldDef.SetFieldName(Value: String);
begin
  if (Trim(Value) <> '') then
    FFieldName := Value;
end;

procedure TNNFieldDef.SetFieldValue(Value: Variant);
var
  xFieldValue: Double;
begin
  xFieldValue := 0;
  case FNormType of
    ntNone: xFieldValue := Value;
    ntLinear: xFieldValue := ValueToLinearNorm(Value);
    ntSigmoid: xFieldValue := ValueToSigmoidNorm(Value);
  end;
  if FNeuron <> nil then
    FNeuron.Axon := xFieldValue;
end;

procedure TNNFieldDef.SetMaxValue(const Value: Double);
begin
  FMaxValue := Value;
end;

procedure TNNFieldDef.SetMinValue(const Value: Double);
begin
  FMinValue := Value;
end;

procedure TNNFieldDef.SetNormType(const Value: TNormType);
begin
  FNormType := Value;
end;

function TNNFieldDef.SigmoidNormToValue(Value: Double): Double;
begin
  Result := -Ln(1 / Value - 1) / FAlpha;
end;

function TNNFieldDef.ValueToLinearNorm(Value: Double): Double;
begin
  Result := (Value - FMinValue) / (FMaxValue - FMinValue);
end;

function TNNFieldDef.ValueToSigmoidNorm(Value: Double): Double;
begin
  Result := 1 / (1 + Exp(-FAlpha * Value));
end;

{ TNNFieldDefs }

constructor TNNFieldDefs.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TNNFieldDef);
end;

function TNNFieldDefs.FieldByName(AFieldName: String): TNNFieldDef;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Count - 1 do
  begin
    if Items[i].FieldName = AFieldName then
    begin
      Result := Items[i];
      Exit;
    end;
  end;
end;

function TNNFieldDefs.GetEnumerator: TNNFieldDefEnumerator;
begin
  Result := TNNFieldDefEnumerator.Create(Self);
end;

function TNNFieldDefs.GetField(Index: Integer): TNNFieldDef;
begin
  Result := TNNFieldDef(inherited Items[Index]);
end;

function TNNFieldDefs.GetFieldValues(AFieldName: String): Variant;
var
  someField: TNNFieldDef;
begin
  someField := FieldByName(AFieldName);
  if someField = nil then
    raise Exception.Create(SFieldNotFoundError);
  Result := someField.FieldValue;
end;

procedure TNNFieldDefs.SetField(Index: Integer; Value: TNNFieldDef);
begin
  inherited Items[Index] := Value;
end;

procedure TNNFieldDefs.SetFieldValues(AFieldName: String; const Value: Variant);
var
  someField: TNNFieldDef;
begin
  someField := FieldByName(AFieldName);
  if someField = nil then
    raise Exception.Create(SFieldNotFoundError);
  someField.FieldValue := Value;
end;

{ TDataBridge }

procedure TDataBridge.Connect;
var
  xInp, xOut: Integer;
  xFieldDef: TNNFieldDef;
begin
  if not Assigned(FNeuralNetwork) then Exit;
  xInp := 0;
  xOut := 0;
  for xFieldDef in FFieldDefs do
  begin
    if xFieldDef.FieldKind = fkInput then
    begin
      xFieldDef.FNeuron := FNeuralNetwork.Layer[0].Neuron[xInp];
      Inc(xInp);
    end;
    if xFieldDef.FieldKind = fkOutput then
    begin
      xFieldDef.FNeuron := FNeuralNetwork.Layer[FNeuralNetwork.Count - 1].Neuron[xOut];
      Inc(xOut);
    end;
  end;
end;

constructor TDataBridge.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFieldDefs := TNNFieldDefs.Create(Self);
end;

destructor TDataBridge.Destroy;
begin
  FFieldDefs.Free;
  inherited;
end;

function TDataBridge.ExportToXML(ExportWithHeader: Boolean): String;
var
  Writer: TXMLWriter;
begin
  Writer := TXMLWriter.Create;
  try
    if ExportWithHeader then
      Writer.WriteHeader;
    Writer.WriteChild(DATABRIDGE_XML_TAG, SaveToXMLWriter);
    Result := Writer.ContentToString;
  finally
    Writer.Free;
  end;
end;

function TDataBridge.FieldByName(AFieldName: String): TNNFieldDef;
begin
  Result := FFieldDefs.FieldByName(AFieldName);
end;

function TDataBridge.GetFieldValues(AFieldName: String): Variant;
begin
  Result := FFieldDefs.FieldValues[AFieldName];
end;

function TDataBridge.GetInputCount: Integer;
var
  xField: TNNFieldDef;
begin
  Result := 0;
  for xField in FFieldDefs do
    if xField.FieldKind = fkInput then
      Inc(Result);
end;

function TDataBridge.GetOutputCount: Integer;
var
  xField: TNNFieldDef;
begin
  Result := 0;
  for xField in FFieldDefs do
    if xField.FieldKind = fkOutput then
      Inc(Result);
end;

procedure TDataBridge.LoadFromStream(Stream: TStream);
var
  Reader: TTaggedReader;
begin
  if not Assigned(Stream) then
    raise EStreamError.Create(SStreamReadError);

  Reader := TTaggedReader.Create(Stream, 1024);
  try
    Reader.ReadSignature;
    while Reader.NextTag <> TAG_EOF do
      case Reader.CurrentTag of
        DATABRIDGE_TAG:
          Reader.ReadBinary(LoadFromReader);
      else
        Reader.SkipValue;
      end;
  finally
    Reader.Free;
  end;
end;

procedure TDataBridge.LoadFromReader(Reader: TTaggedReader);
begin
  FFieldDefs.Clear;
  FFieldDefs.BeginUpdate;
  try
    while Reader.NextTag <> TAG_EOF do
      case Reader.CurrentTag of
        DATABRIDGE_FIELD_ITEM_TAG:
          Reader.ReadBinary(TNNFieldDef(FFieldDefs.Add).LoadFromReader);
      else
        Reader.SkipValue;
      end;
  finally
    FFieldDefs.EndUpdate;
  end;
end;

function TDataBridge.SaveConfig: Boolean;
begin
  Result := FFieldDefs.Count <> 0;
end;

procedure TDataBridge.SaveToStream(Stream: TStream);
var
  Writer: TTaggedWriter;
begin
  if not Assigned(Stream) then
    raise EStreamError.Create(SStreamWriteError);

  Writer := TTaggedWriter.Create(Stream, 1024);
  try
    Writer.WriteSignature;
    Writer.WriteBinary(DATABRIDGE_TAG, SaveToWriter);
    Writer.WriteEof;
  finally
    Writer.Free;
  end;
end;

procedure TDataBridge.SaveToWriter(Writer: TTaggedWriter);
var
  Field: TNNFieldDef;
begin
  for Field in FFieldDefs do
    Writer.WriteBinary(DATABRIDGE_FIELD_ITEM_TAG, Field.SaveToWriter);
  Writer.WriteEof;
end;

procedure TDataBridge.SaveToXMLWriter(Writer: TXMLWriter);
var
  Field: TNNFieldDef;
begin
  for Field in FFieldDefs do
    Writer.WriteChild(DATABRIDGE_FIELD_ITEM_XML_TAG, Field.SaveToXMLWriter);
end;

procedure TDataBridge.SetFieldDefs(const Value: TNNFieldDefs);
begin
  FFieldDefs.Assign(Value);
end;

procedure TDataBridge.SetFieldValues(AFieldName: String; const Value: Variant);
begin
  FFieldDefs.FieldValues[AFieldName] := Value;
end;

{ TNNFieldDefs.TNNFieldDefEnumerator }

constructor TNNFieldDefs.TNNFieldDefEnumerator.Create(
  ACollection: TNNFieldDefs);
begin
  FIndex := -1;
  FCollection := ACollection;
end;

function TNNFieldDefs.TNNFieldDefEnumerator.GetCurrent: TNNFieldDef;
begin
  Result := FCollection.Items[FIndex];
end;

function TNNFieldDefs.TNNFieldDefEnumerator.MoveNext: Boolean;
begin
  Result := FIndex < FCollection.Count - 1;
  if Result then
    Inc(FIndex);
end;

end.
