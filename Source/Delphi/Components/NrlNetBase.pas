unit NrlNetBase;

interface

uses
  SysUtils, Classes, Types, NrlNetIO, Tags;

resourcestring
  SStreamReadError = 'Stream read error!';
  SStreamWriteError = 'Stream write error!';
  SSynapsesIndexError = 'Synapses index out of range (%d)';
  SNeuronIndexError = 'Neuron index out of range (%d)';
  SLayerIndexError = 'Layer index out of range (%d)';
  SGetNextImageError = 'OnGetNextImage must be assigned!';

const
  DEFAULT_ALPHA = 2;
  DEFAULT_DELTA_CPLS_RP = 1.2;
  DEFAULT_DELTA_CMIN_RP = 0.5;

type

  { Exception classes }

  EGetNextImageError = class(Exception);

  { Forward class declarations }

  TNeuralNetworkControl = class;
  TNeuron = class;

  { TSynapse class }

  TSynapse = class
  private
    FSignal: Double;
    FPrevGradient: Double;
    FDelta: Double;
    FGradient: Double;
    FNeuron: TNeuron;
    FWeight: Double;
    FDeltaWeight: Double;
    function GetSignal: Double;
    procedure SetSignal(const Value: Double);
  public
    constructor Create;
    property Signal: Double read GetSignal write SetSignal;
    property Weight: Double read FWeight write FWeight;
    property Neuron: TNeuron read FNeuron write FNeuron;
    //resilient propagation support
    property Gradient: Double read FGradient write FGradient;
    property DeltaWeight: Double read FDeltaWeight write FDeltaWeight;
    property Delta: Double read FDelta write FDelta;
    property PrevGradient: Double read FPrevGradient write FPrevGradient;
  end;

  { TNeuron class }

  TNeuron = class(TObject)
  private
    FAxon: Double;
    FSynapses: array of TSynapse;
    FLocalError: Double;
    FCount: Integer;
    function GetState: Double;
    procedure SetAxon(const Value: Double);
    function GetSynapse(Index: Integer): TSynapse;
    procedure SetLocalError(const Value: Double);
  public
    property Axon: Double read FAxon write SetAxon;
    property Synapse[Index: Integer]: TSynapse read GetSynapse;
    property Count: Integer read FCount;
    property State: Double read GetState;
    property LocalError: Double read FLocalError write SetLocalError;
    constructor Create;
    destructor Destroy; override;
    procedure Add;
    procedure Delete(Index: Integer);
    procedure Clear;
  end;

  { TLayer class }

  TLayer = class(TObject)
  private
    FNeurons: array of TNeuron;
    FCount: Integer;
    FIsHidden: Boolean;
    function GetNeuron(Index: Integer): TNeuron;
  public
    property Neuron[Index: Integer]: TNeuron read GetNeuron;
    property Count: Integer read FCount;
    property IsHidden: Boolean read FIsHidden write FIsHidden;
    constructor Create;
    destructor Destroy; override;
    procedure Add;
    procedure Clear;
    procedure Delete(Index: Integer);
  end;

  { TNeuralNetwork class }

  TOnGetNextImage = procedure(InputVector, TargetVector: TDoubleDynArray;
    InputCount, OuputCount: Integer; var IsLastImage: Boolean) of object;

  TNeuralNetwork = class(TComponent)
  private
    FNNControls: TList;
    FAlpha: Double;
    FStop: Boolean;
    FContinue: Boolean;
    FUseDataBridge: Boolean;
    FDCorMinus: Double;
    FDCorPlus: Double;
    FLayers: array of TLayer;
    FCount: Integer;
    FOnEpochPassed: TNotifyEvent;
    FOnAfterTeach: TNotifyEvent;
    FOnGetNextImage: TOnGetNextImage;
    FEpoch: Integer;
    procedure SetDCorMinus(const Value: Double);
    procedure SetDCorPlus(const Value: Double);
    function DActivation(State: Double): Double;
    function GetLayer(Index: Integer): TLayer;
    procedure SetAlpha(const Value: Double);
    procedure IncNNControl(NNControl: TNeuralNetworkControl);
    procedure DecNNControl(NNControl: TNeuralNetworkControl);
    procedure SetOnAfterTeach(const Value: TNotifyEvent);
    procedure SetStop(const Value: Boolean);
    procedure SetContinue(const Value: Boolean);
    procedure SetOnEpochPassed(const Value: TNotifyEvent);
    procedure SetOnGetNextImage(const Value: TOnGetNextImage);
    procedure SetUseDataBridge(const Value: Boolean);
    procedure SaveToWriter(Writer: TTaggedWriter);
    procedure SaveToXMLWriter(Writer: TXMLWriter);
    procedure LoadFromReader(Reader: TTaggedReader);
    function Activation(State: Double): Double;
    procedure BackPropagation(TargetVector: TDoubleDynArray);
    procedure ComputeGradient;
    procedure Init;
    procedure Learn;
    procedure Update;
  protected
    { Design - time support }
    procedure DefineProperties(Filer: TFiler); override;
  public
    property Layer[Index: Integer]: TLayer read GetLayer;
    property Count: Integer read FCount;
    property Epoch: Integer read FEpoch;
    property Stop: Boolean read FStop write SetStop;
    property Continue: Boolean read FContinue write SetContinue;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Propagate;
    procedure Add(ACount: Integer); virtual;
    procedure Clear;
    procedure Delete(Index: Integer);
    procedure FullConnect;
    procedure Teach;
    procedure SaveToStream(Stream: TStream);
    procedure LoadFromStream(Stream: TStream);
    function ExportToXML(ExportWithHeader: Boolean = False): String;
    procedure Assign(Source: TPersistent); override;
  published
    property Alpha: Double read FAlpha write SetAlpha;
    property UseDataBridge: Boolean read FUseDataBridge write SetUseDataBridge;
    property DCorPlus: Double read FDCorPlus write SetDCorPlus;
    property DCorMinus: Double read FDCorMinus write SetDCorMinus;
    property OnEpochPassed: TNotifyEvent read FOnEpochPassed write SetOnEpochPassed;
    property OnAfterTeach: TNotifyEvent read FOnAfterTeach write SetOnAfterTeach;
    property OnGetNextImage: TOnGetNextImage read FOnGetNextImage write SetOnGetNextImage;
  end;

  { TNeuralNetworkControl }

  TNeuralNetworkControl = class(TComponent)
  protected
    FNeuralNetwork: TNeuralNetwork;
    procedure SetNeuralNetwork(const Value: TNeuralNetwork);
    procedure SaveToWriter(Writer: TTaggedWriter); virtual; abstract;
    procedure LoadFromReader(Reader: TTaggedReader); virtual; abstract;
    procedure SaveToXMLWriter(Writer: TXMLWriter); virtual; abstract;
    { Design - time support }
    procedure DefineProperties(Filer: TFiler); override;
    function SaveConfig: Boolean; virtual; abstract;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SaveToStream(Stream: TStream); virtual; abstract;
    procedure LoadFromStream(Stream: TStream); virtual; abstract;
    function ExportToXML(ExportWithHeader: Boolean = False): String; virtual; abstract;
  published
    property NeuralNetwork: TNeuralNetwork read FNeuralNetwork write SetNeuralNetwork;
  end;

procedure Register;

implementation

{$R NrlNetBase.res}

uses NrlNetDataManagement;

procedure Register;
begin
  RegisterComponents('Neural Networks',
   [TNeuralNetwork, TDataBridge]);
end;


{ TSynapse }

constructor TSynapse.Create;
begin
  FSignal := 0;
  FPrevGradient := 1;
  FDelta := 0;
  FGradient := 0;
  FNeuron := nil;
  FWeight := 0;
  FDeltaWeight := 0;
end;

function TSynapse.GetSignal: Double;
begin
  if Neuron <> nil then
    Result := Neuron.Axon
  else
    Result := FSignal;
end;

procedure TSynapse.SetSignal(const Value: Double);
begin
  FSignal := Value;
end;

{ TNeuron }

procedure TNeuron.Add;
begin
  Inc(FCount);
  SetLength(FSynapses, FCount);
  FSynapses[FCount - 1] := TSynapse.Create;
end;

procedure TNeuron.Clear;
var
  i: Integer;
begin
  for i := 0 to FCount - 1 do
    FSynapses[i].Free;
  FSynapses := nil;
  FCount := 0;
end;

constructor TNeuron.Create;
begin
  inherited;
  FSynapses := nil;
  FCount := 0;
  Axon := 0;
end;

procedure TNeuron.Delete(Index: Integer);
var
  i: Integer;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ERangeError.CreateFmt(SSynapsesIndexError, [Index]);
  for i := Index to FCount - 2 do
  begin
    FSynapses[i].Free;
    FSynapses[i] := FSynapses[i + 1];
  end;
  if Index = FCount - 1 then
    FSynapses[Index].Free;
  Dec(FCount);
  SetLength(FSynapses, FCount);
end;

destructor TNeuron.Destroy;
begin
  Clear;
  inherited;
end;

function TNeuron.GetState: Double;
var
  i: Integer;
  sum: Double;
begin
  sum := 0;
  for i := 0 to Count - 1 do
    sum := sum + Synapse[i].Weight * Synapse[i].Signal;
  Result := sum;
end;

function TNeuron.GetSynapse(Index: Integer): TSynapse;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ERangeError.CreateFmt(SSynapsesIndexError, [Index]);
  Result := FSynapses[Index];
end;

procedure TNeuron.SetAxon(const Value: Double);
begin
  FAxon := Value;
end;

procedure TNeuron.SetLocalError(const Value: Double);
begin
  FLocalError := Value;
end;

{ TLayer }

procedure TLayer.Add;
begin
  Inc(FCount);
  SetLength(FNeurons, FCount);
  FNeurons[Count - 1] := TNeuron.Create;
end;

procedure TLayer.Clear;
var
  i: Integer;
begin
  for i := 0 to Count - 1 do
    FNeurons[i].Free;
  FNeurons := nil;
  FCount := 0;
end;

constructor TLayer.Create;
begin
  inherited;
  FNeurons := nil;
  FCount := 0;
  FIsHidden := False;
end;

procedure TLayer.Delete(Index: Integer);
var
  i: Integer;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ERangeError.CreateFmt(SNeuronIndexError, [Index]);
  FNeurons[Index].Free;
  for i := Index to Count - 2 do
    FNeurons[i] := FNeurons[i + 1];
  Dec(FCount);
  SetLength(FNeurons, FCount);
end;

destructor TLayer.Destroy;
begin
  Clear;
  inherited;
end;

function TLayer.GetNeuron(Index: Integer): TNeuron;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ERangeError.CreateFmt(SNeuronIndexError, [Index]);
  Result := FNeurons[Index];
end;

{ TNeuralNetwork }

procedure TNeuralNetwork.BackPropagation(TargetVector: TDoubleDynArray);
var
  i, j, k: Integer;
  tmp: Double;
begin
  for j := 0 to Layer[Count - 1].Count - 1 do
  begin
    with Layer[Count - 1].Neuron[j] do
      LocalError := (Axon - TargetVector[j]) * DActivation(State);
  end;
  for i := Count - 2 downto 1 do
    for j := 0 to Layer[i].Count - 1 do
    begin
      tmp := 0;
      for k := 0 to Layer[i + 1].Count - 1 do
        tmp := tmp + Layer[i + 1].Neuron[k].LocalError
          * Layer[i + 1].Neuron[k].Synapse[j].Weight;
      Layer[i].Neuron[j].LocalError := tmp * DActivation(Layer[i].Neuron[j].State);
    end;

end;

procedure TNeuralNetwork.ComputeGradient;
var
  i, j, k: Integer;
begin
  for i := 1 to Count - 1 do
    for j := 0 to Layer[i].Count - 1 do
      for k := 0 to Layer[i].Neuron[j].Count - 1 do
        with Layer[i].Neuron[j] do
          Synapse[k].Gradient := Synapse[k].Gradient + LocalError * Layer[i - 1].Neuron[k].Axon;
end;

function TNeuralNetwork.DActivation(State: Double): Double;
var
  tmp: Double;
begin
  tmp := Activation(State);
  Result := tmp * (1 - tmp);
end;

procedure TNeuralNetwork.Init;
var
  i, j, k: Integer;
begin
  Randomize;
  for i := 1 to Count - 1 do
    for j := 0 to Layer[i].Count - 1 do
      for k := 0 to Layer[i].Neuron[j].Count - 1 do
      begin
        with Layer[i].Neuron[j].Synapse[k] do
        begin
          if not FContinue then
            Weight := Random;
          Delta := 0.1;
          PrevGradient := 1;
          Gradient := 0;
        end;
      end;
end;

procedure TNeuralNetwork.Learn;
var
  l, n, s: Integer;
begin
  for l := 1 to Count - 1 do
    for n := 0 to Layer[l].Count - 1 do
      for s := 0 to Layer[l].Neuron[n].Count - 1 do
        with Layer[l].Neuron[n].Synapse[s] do
        begin
          if Gradient * PrevGradient > 0 then
            Delta := Delta * DCorPlus
          else
            Delta := Delta * DCorMinus;

          if Gradient > 0 then
            DeltaWeight:= -Delta
          else
            if Gradient < 0 then
              DeltaWeight := Delta
            else
              DeltaWeight := 0;
        end;
end;

procedure TNeuralNetwork.SetDCorMinus(const Value: Double);
begin
  FDCorMinus := Value;
end;

procedure TNeuralNetwork.SetDCorPlus(const Value: Double);
begin
  FDCorPlus := Value;
end;

procedure TNeuralNetwork.Teach;
var
  IsLastImage: Boolean;
  Index: Integer;
  InputVector, TargetVector: TDoubleDynArray;
begin
  if not Assigned(FOnGetNextImage) then
    raise EGetNextImageError.Create(SGetNextImageError);
  SetLength(InputVector, Layer[0].Count);
  SetLength(TargetVector, Layer[Count - 1].Count);
  Stop := False;
  FEpoch := 0;
  IsLastImage := False;
  Init;
  try
    repeat
      while not IsLastImage do
      begin
        FOnGetNextImage(InputVector, TargetVector, Layer[0].Count,
          Layer[Count - 1].Count, IsLastImage);
        if UseDataBridge then
          for Index := 0 to Layer[Count - 1].Count - 1 do
            TargetVector[Index] := Layer[Count - 1].Neuron[Index].Axon
        else
          for Index := 0 to Layer[0].Count - 1 do
            Layer[0].Neuron[Index].Axon := InputVector[Index];
        Propagate;
        BackPropagation(TargetVector);
        ComputeGradient;
      end;
      IsLastImage := False;
      Learn;
      Update;
      if Assigned(FOnEpochPassed) then
        FOnEpochPassed(Self);
      Inc(FEpoch);
    until Stop = True;
    if Assigned(FOnAfterTeach) then
      FOnAfterTeach(Self);
  finally
    SetLength(InputVector, 0);
    SetLength(TargetVector, 0);
  end;
end;

procedure TNeuralNetwork.Update;
var
  i, j, k: Integer;
begin
  for i := 1 to Count - 1 do
    for j := 0 to Layer[i].Count - 1 do
      for k := 0 to Layer[i].Neuron[j].Count - 1 do
      begin
        with Layer[i].Neuron[j].Synapse[k] do
        begin
          Weight := Weight + DeltaWeight;
          PrevGradient := Gradient;
          Gradient := 0;
        end;
      end;
end;

procedure TNeuralNetwork.Clear;
var
  i: Integer;
begin
  if Count > 0 then
    for i := 0 to Count - 1 do
      FLayers[i].Free;
  FLayers := nil;
  FCount := 0;
end;

constructor TNeuralNetwork.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAlpha := DEFAULT_ALPHA;
  FLayers := nil;
  FCount := 0;
  FStop := False;
  FContinue := False;
  FEpoch := 0;
  FOnEpochPassed := nil;
  FOnAfterTeach := nil;
  FOnGetNextImage := nil;
  FUseDataBridge := False;
  FDCorMinus := DEFAULT_DELTA_CMIN_RP;
  FDCorPlus := DEFAULT_DELTA_CPLS_RP;
  FNNControls := TList.Create;
end;

destructor TNeuralNetwork.Destroy;
begin
  Clear;
  if FNNControls <> nil then
    while FNNControls.Count > 0 do
      DecNNControl(FNNControls.Last);
  FNNControls.Free;
  inherited;
end;

function TNeuralNetwork.ExportToXML(ExportWithHeader: Boolean): String;
var
  Writer: TXMLWriter;
begin
  Writer := TXMLWriter.Create;
  try
    if ExportWithHeader then
      Writer.WriteHeader;
    Writer.WriteChild(NEURALNETWORK_XML_TAG, SaveToXMLWriter);
    Result := Writer.ContentToString;
  finally
    Writer.Free;
  end;
end;

procedure TNeuralNetwork.FullConnect;
var
  i, j, k: Integer;
begin
  for i := 1 to Count - 1 do
    for j := 0 to FLayers[i].Count - 1 do
    begin
      if FLayers[i].Neuron[j].Count <> 0 then
      begin
        k := 0;
        repeat
          if FLayers[i].Neuron[j].Synapse[k].Neuron <> FLayers[i - 1].Neuron[k]
          then
            FLayers[i].Neuron[j].Delete(k)
          else
            Inc(k);
        until k = FLayers[i].Neuron[j].Count;
      end;
      if FLayers[i].Neuron[j].Count < FLayers[i - 1].Count then
      for k := FLayers[i].Neuron[j].Count to FLayers[i-1].Count - 1 do
      begin
        FLayers[i].Neuron[j].Add;
        FLayers[i].Neuron[j].Synapse[k].Neuron := FLayers[i - 1].Neuron[k];
        FLayers[i].Neuron[j].Synapse[k].Weight := Random;
      end;
    end;
end;

function TNeuralNetwork.GetLayer(Index: Integer): TLayer;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ERangeError.CreateFmt(SLayerIndexError, [Index]);
  Result := FLayers[Index];
end;

procedure TNeuralNetwork.IncNNControl(NNControl: TNeuralNetworkControl);
begin
  FNNControls.Add(NNControl);
  NNControl.FNeuralNetwork := Self;
end;

procedure TNeuralNetwork.SetAlpha(const Value: Double);
begin
  FAlpha := Value;
end;

function TNeuralNetwork.Activation(State: Double): Double;
begin
  Result := 1 / (1 + Exp(-Alpha * State));
end;

procedure TNeuralNetwork.Propagate;
var
  i, j: Integer;
begin
  for i := 1 to Count - 1 do
    for j := 0 to Layer[i].Count - 1 do
      Layer[i].Neuron[j].Axon := Activation(Layer[i].Neuron[j].State);
end;

procedure TNeuralNetwork.Add(ACount: Integer);
var
  i: Integer;
begin
  Inc(FCount);
  SetLength(FLayers, FCount);
  FLayers[Count - 1] := TLayer.Create;
  if FCount > 2 then
    FLayers[FCount - 2].IsHidden := True;
  for i := 1 to ACount do
    Layer[Count - 1].Add;
end;

procedure TNeuralNetwork.Assign(Source: TPersistent);
var
  l, n, s: Integer;
  Net: TNeuralNetwork;
begin
  if Source is TNeuralNetwork then
  begin
  Net := TNeuralNetwork(Source);
  Clear;
  Alpha := Net.Alpha;
  for l := 0 to Net.Count - 1 do
    Add(Net.Layer[l].Count);
  FullConnect;
  for l := 1 to Net.Count - 1 do
    for n := 0 to Net.Layer[l].Count - 1 do
      for s := 0 to Net.Layer[l].Neuron[n].Count - 1 do
        begin
          Layer[l].Neuron[n].Synapse[s].Weight := Net.Layer[l].Neuron[n].Synapse[s].Weight;
        end;
  end else inherited Assign(Source);
end;

procedure TNeuralNetwork.Delete(Index: Integer);
var
  i: Integer;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ERangeError.CreateFmt(SLayerIndexError, [Index]);
  FLayers[Index].Free;
  for i := Index to Count - 2 do
    FLayers[i] := FLayers[i + 1];
  Dec(FCount);
  SetLength(FLayers, FCount);
end;

procedure TNeuralNetwork.LoadFromReader(Reader: TTaggedReader);
var
  Buffer: Double;
  l, n, s: Integer;
  xWeights: array of Double;
  idx: Integer;
begin
  Clear;
  idx := 0;
  while Reader.NextTag <> TAG_EOF do
    case Reader.CurrentTag of
      NEURALNETWORK_ALPHA_TAG:
        FAlpha := Reader.ReadDouble;
      NEURALNETWORK_DELTA_CPLS_RP_TAG:
        FDCorPlus := Reader.ReadDouble;
      NEURALNETWORK_DELTA_CMIN_RP_TAG:
        FDCorMinus := Reader.ReadDouble;
      NEURALNETWORK_USE_DATABRIDGE_TAG:
        FUseDataBridge := Reader.ReadBoolean;
      NEURALNETWORK_NEURON_COUNT_TAG:
        Add(Reader.ReadInteger);
      NEURALNETWORK_SYNAPSES_WEIGHT_TAG:
      begin
        Buffer := Reader.ReadDouble;
        SetLength(xWeights, idx + 1);
        xWeights[idx] := Buffer;
        Inc(idx);
      end;
    else
      Reader.SkipValue;
    end;
  FullConnect;
  idx := 0;
  for l := 1 to Count - 1 do
    for n := 0 to Layer[l].Count - 1 do
      for s := 0 to Layer[l].Neuron[n].Count - 1 do
        begin
          Layer[l].Neuron[n].Synapse[s].Weight := xWeights[idx];
          Inc(idx);
        end;
end;

procedure TNeuralNetwork.LoadFromStream(Stream: TStream);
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
        NEURALNETWORK_TAG:
          Reader.ReadBinary(LoadFromReader);
      else
        Reader.SkipValue;
      end;
  finally
    Reader.Free;
  end;
end;

procedure TNeuralNetwork.SaveToStream(Stream: TStream);
var
  Writer: TTaggedWriter;
begin
  if not Assigned(Stream) then
    raise EStreamError.Create(SStreamWriteError);

  Writer := TTaggedWriter.Create(Stream, 1024);
  try
    Writer.WriteSignature;
    Writer.WriteBinary(NEURALNETWORK_TAG, SaveToWriter);
    Writer.WriteEof;
  finally
    Writer.Free;
  end;
end;

procedure TNeuralNetwork.SaveToWriter(Writer: TTaggedWriter);
var
  Buffer: Double;
  l, n, s: Integer;
begin
  Writer.WriteDouble(NEURALNETWORK_ALPHA_TAG, FAlpha);
  Writer.WriteDouble(NEURALNETWORK_DELTA_CPLS_RP_TAG, FDCorPlus);
  Writer.WriteDouble(NEURALNETWORK_DELTA_CMIN_RP_TAG, FDCorMinus);
  Writer.WriteBoolean(NEURALNETWORK_USE_DATABRIDGE_TAG, FUseDataBridge);
  for l := 0 to Count - 1 do
    Writer.WriteInteger(NEURALNETWORK_NEURON_COUNT_TAG, Layer[l].Count);
  for l := 1 to Count - 1 do
    for n := 0 to Layer[l].Count - 1 do
      for s := 0 to Layer[l].Neuron[n].Count - 1 do
      begin
        Buffer := Layer[l].Neuron[n].Synapse[s].Weight;
        Writer.WriteDouble(NEURALNETWORK_SYNAPSES_WEIGHT_TAG, Buffer);
      end;
  Writer.WriteEof;
end;

procedure TNeuralNetwork.SaveToXMLWriter(Writer: TXMLWriter);
var
  Buffer: Double;
  l, n, s: Integer;
begin
  Writer.WriteDouble(NEURALNETWORK_ALPHA_XML_TAG, FAlpha);
  Writer.WriteDouble(NEURALNETWORK_DELTA_CPLS_RP_XML_TAG, FDCorPlus);
  Writer.WriteDouble(NEURALNETWORK_DELTA_CMIN_RP_XML_TAG, FDCorMinus);
  Writer.WriteBoolean(NEURALNETWORK_USE_DATABRIDGE_XML_TAG, FUseDataBridge);
  for l := 0 to Count - 1 do
    Writer.WriteInteger(NEURALNETWORK_NEURON_COUNT_XML_TAG, Layer[l].Count);
  for l := 1 to Count - 1 do
    for n := 0 to Layer[l].Count - 1 do
      for s := 0 to Layer[l].Neuron[n].Count - 1 do
      begin
        Buffer := Layer[l].Neuron[n].Synapse[s].Weight;
        Writer.WriteDouble(NEURALNETWORK_SYNAPSES_WEIGHT_XML_TAG, Buffer);
      end;
end;

procedure TNeuralNetwork.DecNNControl(NNControl: TNeuralNetworkControl);
begin
  NNControl.FNeuralNetwork := nil;
  FNNControls.Remove(NNControl);
end;

procedure TNeuralNetwork.DefineProperties(Filer: TFiler);
begin
  inherited DefineProperties(Filer);
  Filer.DefineBinaryProperty('Config', LoadFromStream, SaveToStream, Count > 0);
end;

procedure TNeuralNetwork.SetContinue(const Value: Boolean);
begin
  FContinue := Value;
end;

procedure TNeuralNetwork.SetOnAfterTeach(const Value: TNotifyEvent);
begin
  FOnAfterTeach := Value;
end;

procedure TNeuralNetwork.SetOnEpochPassed(const Value: TNotifyEvent);
begin
  FOnEpochPassed := Value;
end;

procedure TNeuralNetwork.SetOnGetNextImage(const Value: TOnGetNextImage);
begin
  FOnGetNextImage := Value;
end;

procedure TNeuralNetwork.SetStop(const Value: Boolean);
begin
  FStop := Value;
end;

procedure TNeuralNetwork.SetUseDataBridge(const Value: Boolean);
begin
  FUseDataBridge := Value;
end;

{ TNeuralNetworkControl }

constructor TNeuralNetworkControl.Create(AOwner: TComponent);
begin
  inherited;
  FNeuralNetwork := nil;
end;

procedure TNeuralNetworkControl.DefineProperties(Filer: TFiler);
begin
  inherited DefineProperties(Filer);
  Filer.DefineBinaryProperty('Config', LoadFromStream, SaveToStream, SaveConfig);
end;

destructor TNeuralNetworkControl.Destroy;
begin
  SetNeuralNetwork(nil);
  inherited;
end;

procedure TNeuralNetworkControl.SetNeuralNetwork(
  const Value: TNeuralNetwork);
begin
  if FNeuralNetwork <> nil then FNeuralNetwork.DecNNControl(Self);
  if Value <> nil then Value.IncNNControl(Self);
end;

end.
