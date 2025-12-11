object frmMain: TfrmMain
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = #1050#1083#1072#1089#1089#1080#1092#1080#1082#1072#1094#1080#1103' '#1080#1088#1080#1089#1086#1074' '#1060#1080#1096#1077#1088#1072
  ClientHeight = 119
  ClientWidth = 329
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  Position = poDesktopCenter
  PixelsPerInch = 96
  TextHeight = 13
  object Label1: TLabel
    Left = 8
    Top = 8
    Width = 106
    Height = 13
    Caption = #1044#1083#1080#1085#1072' '#1095#1072#1096#1077#1083#1080#1089#1090#1080#1082#1072':'
  end
  object Label2: TLabel
    Left = 8
    Top = 32
    Width = 114
    Height = 13
    Caption = #1064#1080#1088#1080#1085#1072' '#1095#1072#1096#1077#1083#1080#1089#1090#1080#1082#1072':'
  end
  object Label3: TLabel
    Left = 177
    Top = 8
    Width = 86
    Height = 13
    Caption = #1044#1083#1080#1085#1072' '#1083#1077#1087#1077#1089#1090#1082#1072':'
  end
  object Label4: TLabel
    Left = 177
    Top = 32
    Width = 94
    Height = 13
    Caption = #1064#1080#1088#1080#1085#1072' '#1083#1077#1087#1077#1089#1090#1082#1072':'
  end
  object Label5: TLabel
    Left = 177
    Top = 64
    Width = 36
    Height = 13
    Caption = #1050#1083#1072#1089#1089':'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Tahoma'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object lResult: TLabel
    Left = 217
    Top = 64
    Width = 3
    Height = 13
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'Tahoma'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object Bevel1: TBevel
    Left = 8
    Top = 80
    Width = 311
    Height = 9
    Shape = bsTopLine
  end
  object edtSepalLength: TEdit
    Left = 128
    Top = 8
    Width = 41
    Height = 21
    NumbersOnly = True
    TabOrder = 0
    Text = '0'
  end
  object edtSepalWidth: TEdit
    Left = 128
    Top = 32
    Width = 41
    Height = 21
    NumbersOnly = True
    TabOrder = 1
    Text = '0'
  end
  object edtPetalLength: TEdit
    Left = 278
    Top = 8
    Width = 41
    Height = 21
    NumbersOnly = True
    TabOrder = 2
    Text = '0'
  end
  object edtPetalWidth: TEdit
    Left = 278
    Top = 32
    Width = 41
    Height = 21
    NumbersOnly = True
    TabOrder = 3
    Text = '0'
  end
  object bLoadFromFile: TButton
    Left = 165
    Top = 87
    Width = 75
    Height = 25
    Caption = #1047#1072#1075#1088#1091#1079#1080#1090#1100
    TabOrder = 4
    OnClick = bLoadFromFileClick
  end
  object bCompute: TButton
    Left = 246
    Top = 87
    Width = 75
    Height = 25
    Caption = #1042#1099#1095#1080#1089#1083#1080#1090#1100
    Enabled = False
    TabOrder = 5
    OnClick = bComputeClick
  end
  object DataBridge1: TDataBridge
    NeuralNetwork = NeuralNetwork1
    FieldDefs = <>
    Left = 72
    Top = 48
  end
  object NeuralNetwork1: TNeuralNetwork
    Alpha = 2.000000000000000000
    UseDataBridge = True
    DCorPlus = 1.200000000000000000
    DCorMinus = 0.500000000000000000
    Left = 16
    Top = 48
  end
end
