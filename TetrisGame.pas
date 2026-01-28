unit TetrisGame;

interface

uses
  Classes, SysUtils, Graphics, Math, Controls;

const
  GRID_ROWS = 20;
  GRID_COLS = 10;
  // CELL_EMPTY marque une cellule vide dans la grille.
  CELL_EMPTY: TColor = -1;
  // Nombre de points par ligne supprimée
  SCORE_PER_LINE = 100;

type
  // Représentation d'un tetromino (pièce) :
  // - Pattern est une matrice 4x4 (on utilise seulement la portion active)
  // - Size indique la taille effective (par exemple 3 pour un T, J, L, S, Z et 4 pour le I)
  // - Color définit la couleur de la pièce
  TTetromino = record
    Pattern: array [0 .. 3, 0 .. 3] of Integer;
    Size: Integer;
    Color: TColor;
  end;

  TTetrisGame = class
  private
    FGrid: array [0 .. GRID_ROWS - 1, 0 .. GRID_COLS - 1] of TColor;
    FCurrentPiece: TTetromino;
    FCurrentX: Integer;
    FCurrentY: Integer;
    FGameOver: Boolean;
    FScore: Integer;
    FOnGameOver: TNotifyEvent;
    procedure ClearFullLines;
    function CheckCollision(NewX, NewY: Integer; const Tet: TTetromino): Boolean;
    procedure PlaceCurrentPiece;
    procedure CreateNewPiece;
    procedure RotateCurrentPieceInternal(var Tet: TTetromino);
  public
    constructor Create;
    procedure InitGame;
    /// Met à jour la position de la pièce (appelée lors d'un tick du Timer)
    procedure UpdateGame;
    procedure MoveLeft;
    procedure MoveRight;
    procedure MoveDown;
    procedure Rotate;
    /// Permet d'accéder à une cellule de la grille (pour l'affichage)
    function GetGridCell(Row, Col: Integer): TColor;
    /// Retourne la pièce en cours
    function GetCurrentPiece: TTetromino;
    function GetCurrentX: Integer;
    function GetCurrentY: Integer;
    /// Indique si le jeu est terminé
    property GameOver: Boolean read FGameOver;
    /// Propriété pour lire le score actuel
    property Score: Integer read FScore;
    /// Événement déclenché lorsqu'une nouvelle pièce ne peut pas être placée (Game Over)
    property OnGameOver: TNotifyEvent read FOnGameOver write FOnGameOver;
  end;

implementation

// Définition des 7 pièces Tetris avec leurs patterns et leur couleur associée.
const
  Tetrominoes: array [0 .. 6] of TTetromino = (
    // I piece : couleur cyan (occupant 4 colonnes)
    (Pattern: ((0, 0, 0, 0), (1, 1, 1, 1), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 4; Color: 16764193),
    // J piece : couleur bleue
    (Pattern: ((1, 0, 0, 0), (1, 1, 1, 0), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 3; Color: 15887375),
    // L piece : couleur orange
    (Pattern: ((0, 0, 1, 0), (1, 1, 1, 0), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 3; Color: 33791),
    // O piece (carré) : couleur jaune
    (Pattern: ((1, 1, 0, 0), (1, 1, 0, 0), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 2; Color: 1956605),
    // S piece : couleur verte
    (Pattern: ((0, 1, 1, 0), (1, 1, 0, 0), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 3; Color: 3263037),
    // T piece : couleur violette
    (Pattern: ((0, 1, 0, 0), (1, 1, 1, 0), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 3; Color: 15741362),
    // Z piece : couleur rouge
    (Pattern: ((1, 1, 0, 0), (0, 1, 1, 0), (0, 0, 0, 0), (0, 0, 0, 0)); Size: 3; Color: 4522219));

  { --- Constructor and game initialization --- }

constructor TTetrisGame.Create;
begin
  inherited Create;
  InitGame;
end;

procedure TTetrisGame.InitGame;
var
  I, J: Integer;
begin
  FGameOver := False;
  FScore := 0; // Initialisation du score
  // On vide la grille
  for I := 0 to GRID_ROWS - 1 do
    for J := 0 to GRID_COLS - 1 do
      FGrid[I, J] := CELL_EMPTY;
  CreateNewPiece;
end;

procedure TTetrisGame.CreateNewPiece;
begin
  // Sélection aléatoire parmi les 7 pièces
  FCurrentPiece := Tetrominoes[Random(7)];
  // Position de départ centrée horizontalement et en haut
  FCurrentX := (GRID_COLS - FCurrentPiece.Size) div 2;
  FCurrentY := 0;
  // Game Over si la pièce entre directement en collision
  if CheckCollision(FCurrentX, FCurrentY, FCurrentPiece) then
  begin
    FGameOver := True;
    if Assigned(FOnGameOver) then
      FOnGameOver(Self);
  end;
end;

{ --- Gestion de la collision et fixation de la pièce --- }

function TTetrisGame.CheckCollision(NewX, NewY: Integer; const Tet: TTetromino): Boolean;
var
  I, J, GridX, GridY: Integer;
begin
  for I := 0 to Tet.Size - 1 do
    for J := 0 to Tet.Size - 1 do
      if Tet.Pattern[I, J] <> 0 then
      begin
        GridX := NewX + J;
        GridY := NewY + I;
        if (GridX < 0) or (GridX >= GRID_COLS) or (GridY < 0) or (GridY >= GRID_ROWS) then
          Exit(True);
        if FGrid[GridY, GridX] <> CELL_EMPTY then
          Exit(True);
      end;
  Result := False;
end;

procedure TTetrisGame.PlaceCurrentPiece;
var
  I, J, GridX, GridY: Integer;
begin
  for I := 0 to FCurrentPiece.Size - 1 do
    for J := 0 to FCurrentPiece.Size - 1 do
      if FCurrentPiece.Pattern[I, J] <> 0 then
      begin
        GridX := FCurrentX + J;
        GridY := FCurrentY + I;
        if (GridX >= 0) and (GridX < GRID_COLS) and (GridY >= 0) and (GridY < GRID_ROWS) then
          FGrid[GridY, GridX] := FCurrentPiece.Color;
      end;
end;

procedure TTetrisGame.ClearFullLines;
var
  I, J, k: Integer;
  Full: Boolean;
begin
  I := GRID_ROWS - 1;
  while I >= 0 do
  begin
    Full := True;
    for J := 0 to GRID_COLS - 1 do
      if FGrid[I, J] = CELL_EMPTY then
      begin
        Full := False;
        Break;
      end;
    if Full then
    begin
      for k := I downto 1 do
        for J := 0 to GRID_COLS - 1 do
          FGrid[k, J] := FGrid[k - 1, J];
      for J := 0 to GRID_COLS - 1 do
        FGrid[0, J] := CELL_EMPTY;

      // Incrementation du score pour chaque ligne supprimée
      FScore := FScore + SCORE_PER_LINE
    end
    else
      Dec(I);
  end;
end;

{ --- Mise à jour du jeu (appelée par exemple à chaque tick du Timer) --- }

procedure TTetrisGame.UpdateGame;
begin
  if FGameOver then
    Exit;
  if not CheckCollision(FCurrentX, FCurrentY + 1, FCurrentPiece) then
    Inc(FCurrentY)
  else
  begin
    PlaceCurrentPiece;
    ClearFullLines;
    CreateNewPiece;
  end;
end;

{ --- Actions de l'utilisateur --- }

procedure TTetrisGame.MoveLeft;
begin
  if not CheckCollision(FCurrentX - 1, FCurrentY, FCurrentPiece) then
    Dec(FCurrentX);
end;

procedure TTetrisGame.MoveRight;
begin
  if not CheckCollision(FCurrentX + 1, FCurrentY, FCurrentPiece) then
    Inc(FCurrentX);
end;

procedure TTetrisGame.MoveDown;
begin
  if not CheckCollision(FCurrentX, FCurrentY + 1, FCurrentPiece) then
    Inc(FCurrentY);
end;

procedure TTetrisGame.RotateCurrentPieceInternal(var Tet: TTetromino);
var
  Temp: TTetromino;
  I, J: Integer;
begin
  Temp.Size := Tet.Size;
  Temp.Color := Tet.Color;
  for I := 0 to Tet.Size - 1 do
    for J := 0 to Tet.Size - 1 do
      Temp.Pattern[J, Tet.Size - 1 - I] := Tet.Pattern[I, J];
  Tet := Temp;
end;

procedure TTetrisGame.Rotate;
var
  Temp: TTetromino;
begin
  Temp := FCurrentPiece;
  RotateCurrentPieceInternal(Temp);
  if not CheckCollision(FCurrentX, FCurrentY, Temp) then
    FCurrentPiece := Temp;
end;

{ --- Accesseurs pour l'affichage --- }

function TTetrisGame.GetGridCell(Row, Col: Integer): TColor;
begin
  if (Row >= 0) and (Row < GRID_ROWS) and (Col >= 0) and (Col < GRID_COLS) then
    Result := FGrid[Row, Col]
  else
    Result := CELL_EMPTY;
end;

function TTetrisGame.GetCurrentPiece: TTetromino;
begin
  Result := FCurrentPiece;
end;

function TTetrisGame.GetCurrentX: Integer;
begin
  Result := FCurrentX;
end;

function TTetrisGame.GetCurrentY: Integer;
begin
  Result := FCurrentY;
end;

end.
