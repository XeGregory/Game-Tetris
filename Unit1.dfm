object Form1: TForm1
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Tetris'
  ClientHeight = 479
  ClientWidth = 618
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poDesktopCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnKeyDown = FormKeyDown
  TextHeight = 15
  object Game: TImage
    Left = 0
    Top = 0
    Width = 618
    Height = 479
    Align = alClient
    ExplicitLeft = 8
    ExplicitTop = 8
    ExplicitWidth = 425
    ExplicitHeight = 105
  end
  object Timer: TTimer
    OnTimer = TimerTimer
    Left = 560
    Top = 24
  end
end
