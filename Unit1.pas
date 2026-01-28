unit Unit1;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls;

type
  TForm1 = class(TForm)
    Game: TImage;
    Timer: TTimer;
    procedure TimerTimer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormDestroy(Sender: TObject);
  private
    { Déclarations privées }
    FPaused: Boolean;
    procedure DrawGame;
    procedure GameOverHandler(Sender: TObject);
    procedure DrawPauseMessage;
  end;

var
  Form1: TForm1;

implementation

uses TetrisGame;
{$R *.dfm}

var
  FGame: TTetrisGame;

  { -------------------------------------------------------------------------------
    Procédure de dessin du jeu. On parcourt d'abord la grille fixe, puis on
    affiche la pièce en cours.
    ------------------------------------------------------------------------------- }
procedure TForm1.DrawGame;
var
  I, J, BlockSize, OffsetX, OffsetY: Integer;
  RectBlock, FRect: TRect;
  CurrentPiece: TTetromino;
  CurrentX, CurrentY: Integer;
  CellColor: TColor;
  sScore: string;
begin
  BlockSize := 30;

  with Game do
  begin
    // Calcul des offsets pour centrer la grille dans le TImage.
    OffsetX := (Game.Width - (GRID_COLS * BlockSize)) div 2;
    OffsetY := (Game.Height - (GRID_ROWS * BlockSize)) div 2;

    Canvas.Brush.Color := 3146496;
    Canvas.FillRect(Rect(0, 0, Width, Height));

    // Affichage de la grille fixe : pour chaque cellule non vide.
    for I := 0 to GRID_ROWS - 1 do
      for J := 0 to GRID_COLS - 1 do
      begin
        CellColor := FGame.GetGridCell(I, J);
        if CellColor <> CELL_EMPTY then
        begin
          Game.Canvas.Brush.Color := CellColor;
          RectBlock := Rect(OffsetX + J * BlockSize, OffsetY + I * BlockSize,
            OffsetX + (J + 1) * BlockSize, OffsetY + (I + 1) * BlockSize);
          Canvas.FillRect(RectBlock);
          Canvas.Pen.Color := 3146496;
          Canvas.Rectangle(RectBlock);
        end;
      end;

    // Affichage de la pièce en cours.
    CurrentPiece := FGame.GetCurrentPiece;
    CurrentX := FGame.GetCurrentX;
    CurrentY := FGame.GetCurrentY;
    for I := 0 to CurrentPiece.Size - 1 do
      for J := 0 to CurrentPiece.Size - 1 do
        if CurrentPiece.Pattern[I, J] <> 0 then
        begin
          Canvas.Brush.Color := CurrentPiece.Color;
          RectBlock := Rect(OffsetX + (CurrentX + J) * BlockSize,
            OffsetY + (CurrentY + I) * BlockSize, OffsetX + (CurrentX + J + 1) * BlockSize,
            OffsetY + (CurrentY + I + 1) * BlockSize);
          Canvas.FillRect(RectBlock);
          Canvas.Pen.Color := 3146496;
          Canvas.Rectangle(RectBlock);
        end;

    // Dessin du cadre autour de la zone de jeu
    FRect := Rect(OffsetX, OffsetY, OffsetX + GRID_COLS * BlockSize,
      OffsetY + GRID_ROWS * BlockSize);
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := clWhite;
    Canvas.Pen.Width := 2;
    Canvas.Rectangle(FRect);

    // Remettre par défaut le style du Brush pour éviter d'affecter d'autres dessins
    Canvas.Brush.Style := bsSolid;

    // Afficher le score sur le canvas
    sScore := Format('Score : %d', [FGame.Score]);
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := 'Arial';
    Canvas.Font.Size := 16;
    Canvas.Font.Color := clWhite;
    Canvas.TextOut(Width - Canvas.TextWidth(sScore) - 10, 10, sScore);
  end;
end;

procedure TForm1.DrawPauseMessage;
var
  sPause: string;
  xPos, yPos: Integer;
begin
  sPause := 'PAUSE';

  with Game do
  begin
    Canvas.Font.Name := 'Arial';
    Canvas.Font.Size := 24;
    Canvas.Font.Color := clWhite;
    // Calculer la position pour centrer le texte sur l'image
    xPos := (Width - Canvas.TextWidth(sPause)) div 2;
    yPos := (Height - Canvas.TextHeight(sPause)) div 2;
    Canvas.TextOut(xPos, yPos, sPause);
  end;
end;

{ -------------------------------------------------------------------------------
  Gestion des entrées clavier pour déplacer et faire tourner la pièce.
  ------------------------------------------------------------------------------- }
procedure TForm1.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    FPaused := not FPaused;
    Timer.Enabled := not FPaused;
    // Redessiner pour afficher le message de pause si nécessaire
    DrawGame;
    if FPaused then
      DrawPauseMessage;
    Exit; // Ne pas traiter d'autres touches lors du basculement de pause
  end;

  // Si le jeu est en pause ou terminé, ne pas traiter d'autres entrées
  if FPaused or FGame.GameOver then
    Exit;

  case Key of
    VK_LEFT:
      FGame.MoveLeft;
    VK_RIGHT:
      FGame.MoveRight;
    VK_DOWN:
      FGame.MoveDown;
    VK_UP:
      FGame.Rotate;
  end;
  DrawGame;
end;

{ -------------------------------------------------------------------------------
  Gestionnaire d'événement pour la fin de partie qui arrête le Timer
  et affiche un message.
  ------------------------------------------------------------------------------- }
procedure TForm1.GameOverHandler(Sender: TObject);
begin
  Timer.Enabled := False;
  ShowMessage('Game Over');

  FGame.InitGame;
  Timer.Enabled := True;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  Self.KeyPreview := True;

  with Game do
  begin
    Width := GRID_COLS * 30;
    Height := GRID_ROWS * 30;
    Picture.Bitmap.SetSize(Width, Height);
    Canvas.Brush.Color := 3146496;
    Canvas.FillRect(Rect(0, 0, Width, Height));

    // Création et initialisation du moteur de jeu
    FGame := TTetrisGame.Create;
    FGame.OnGameOver := GameOverHandler;
  end;

  FPaused := False;

  Timer.Interval := 500; // Vitesse du jeu
  Timer.Enabled := True;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  Timer.Enabled := False;
  FGame.Free;
end;

procedure TForm1.TimerTimer(Sender: TObject);
var
  NewInterval, Level: Integer;
begin
  if not FGame.GameOver then
  begin
    FGame.UpdateGame;
    DrawGame;
    // Calcul du niveau en fonction du score
    Level := FGame.Score div 100;
    // Vitesse de départ à 500 ms, diminuée de 50 ms par niveau.
    NewInterval := 500 - (Level * 50);
    // On définit une limite minimale (par exemple, 100 ms) pour ne pas trop accélérer le jeu.
    if NewInterval < 100 then
      NewInterval := 100;
    // Réaffectation du Timer si l'intervalle a changé.
    Timer.Interval := NewInterval;
  end;
end;

end.
