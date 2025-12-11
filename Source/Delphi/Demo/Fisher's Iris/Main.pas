unit Main;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, NrlNetBase, ExtCtrls, StdCtrls, Types, NrlNetDataManagement;

type
  TfrmMain = class(TForm)
    DataBridge1: TDataBridge;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    edtSepalLength: TEdit;
    edtSepalWidth: TEdit;
    edtPetalLength: TEdit;
    edtPetalWidth: TEdit;
    Label5: TLabel;
    lResult: TLabel;
    Bevel1: TBevel;
    bLoadFromFile: TButton;
    bCompute: TButton;
    NeuralNetwork1: TNeuralNetwork;
    procedure bLoadFromFileClick(Sender: TObject);
    procedure bComputeClick(Sender: TObject);
  private
    FImageCounter: Integer;
    FTrainSet: array[1..3, 1..4] of Integer;
    { Private declarations }
  public
    { Public declarations }
  end;

var
  frmMain: TfrmMain;

implementation

{$R *.dfm}

procedure TfrmMain.bComputeClick(Sender: TObject);
begin
  DataBridge1.FieldValues['Длина чашелистика'] := edtSepalLength.Text;
  DataBridge1.FieldValues['Ширина чашелистика'] := edtSepalWidth.Text;
  DataBridge1.FieldValues['Длина лепестка'] := edtPetalLength.Text;
  DataBridge1.FieldValues['Ширина лепестка'] := edtPetalWidth.Text;
  NeuralNetwork1.Propagate;
  lResult.Caption := DataBridge1.FieldValues['CLASS'];
end;

procedure TfrmMain.bLoadFromFileClick(Sender: TObject);
var
  xDialog: TOpenDialog;
  Stream: TStream;
begin
  xDialog := TOpenDialog.Create(Self);
  try
    xDialog.Filter := 'Файлы Neural Excel (*.nnc)|*.nnc';
    if xDialog.Execute then
    begin
      Stream := TFileStream.Create(xDialog.FileName, fmOpenRead);
      try
        NeuralNetwork1.LoadFromStream(Stream);
        DataBridge1.LoadFromStream(Stream);
      finally
        Stream.Free;
      end;
      DataBridge1.Connect;
      bCompute.Enabled := True;
    end;
  finally
    xDialog.Free;
  end;
end;

end.
