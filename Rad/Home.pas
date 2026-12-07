unit Home;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs, BG, FMX.Objects,
  FMX.Layouts, Profile, Map, FMX.Memo.Types, FMX.Edit, FMX.ScrollBox, FMX.Memo,
  FMX.Controls.Presentation, FMX.StdCtrls, UserSession, MPDB;

type
  TJobInfo = record
    ID: Integer;
    Title, User, Price, Desc: string;
end;

type
  THomeForm = class(TBaseForm)
    userLayout: TLayout;
    userPicture1: TImage;
    Image1: TImage;
    jobPage: TImage;
    map: TImage;
    ScrollBox1: TScrollBox;
    addJobBtn: TImage;
    Image3: TImage;
    jobLayout: TLayout;
    newJob: TLabel;
    Image4: TImage;
    jobTitlePrompt: TLabel;
    jobNameMemo: TMemo;
    jobPricePrompt: TLabel;
    jobPriceEdit: TEdit;
    btnPublish: TCornerButton;
    buttonBack: TImage;
    jobDescLayout: TLayout;
    jobTitle: TLabel;
    Image5: TImage;
    jobGiverName: TLabel;
    jobPrice: TLabel;
    jobDescPrompt: TLabel;
    jobDescMemo: TMemo;
    jobDescText: TLabel;
    buttonBackDesc: TImage;
    btnDeleteJob: TCornerButton;
    procedure userPicture1Click(Sender: TObject);
    procedure GoToMap;
    procedure mapClick(Sender: TObject);
    procedure btnPublishClick(Sender: TObject);
    procedure buttonBackClick(Sender: TObject);
    procedure addJobBtnClick(Sender: TObject);
    procedure buttonBackDescClick(Sender: TObject);
    procedure LoadJobsFromDB;
    procedure SaveJobToDB(const ATitle, APrice, ADesc: string);
    procedure btnDeleteJobClick(Sender: TObject);
  private
  FJobs: TArray<TJobInfo>;
  FSelectedJobID: Integer;

  procedure AddJobCard(const ATitle, AUser, APrice, ADesc: string;
    AID: Integer);

  procedure JobCardClick(Sender: TObject);
  procedure DeleteJobFromDB(AID: Integer);
  public
    { Public declarations }
    property Jobs: TArray<TJobInfo> read FJobs;
  end;

var
  HomeForm: THomeForm;

implementation

{$R *.fmx}


procedure THomeForm.mapClick(Sender: TObject);
begin
  GoToMap;
end;

procedure THomeForm.userPicture1Click(Sender: TObject);
begin
  if ProfileForm = nil then
    ProfileForm := TProfileForm.Create(Application);
  ProfileForm.Show;
  Self.Hide;
end;

procedure THomeForm.btnPublishClick(Sender: TObject);
var
  Title, PriceText, Price: string;
  V: Double;
begin
  Title := Trim(StringReplace(jobNameMemo.Text, sLineBreak, ' ', [rfReplaceAll]));
  if Title = '' then
  begin
    ShowMessage('Unesite naziv posla.');
    Exit;
  end;

  PriceText := Trim(jobPriceEdit.Text);
  if PriceText = '' then
    Price := 'po dogovoru'
  else if TryStrToFloat(PriceText, V) then
    Price := PriceText + ' din/sat'
  else
    Price := PriceText;

  SaveJobToDB(Title, Price, Trim(jobDescMemo.Text));
  LoadJobsFromDB;   // instead of AddJobCard(...)

  jobNameMemo.Text := '';
  jobPriceEdit.Text := '';
  jobDescMemo.Text := '';
  jobLayout.Visible := False;
  userLayout.Visible := True;
end;

procedure THomeForm.buttonBackClick(Sender: TObject);
begin
  jobLayout.Visible := False;
  userLayout.Visible := True;
end;

procedure THomeForm.AddJobCard(const ATitle, AUser, APrice, ADesc: string;
  AID: Integer);
function MakeLabel(AParent: TFmxObject; const AText: string;
    ASize: Single; AAlign: TAlignLayout; AHeight: Single): TLabel;
  begin
    Result := TLabel.Create(AParent);
    Result.Parent := AParent;
    Result.Align := AAlign;
    Result.Height := AHeight;
    Result.StyledSettings := Result.StyledSettings -
      [TStyledSetting.Size, TStyledSetting.FontColor, TStyledSetting.Style];
    Result.TextSettings.Font.Size := ASize;
    Result.TextSettings.FontColor := TAlphaColors.White;
    Result.Text := AText;
    Result.HitTest := False;
  end;
var
  Card: TRectangle;
  Info: TJobInfo;
begin
  Info.ID := AID;
  Info.Title := ATitle;
  Info.User  := AUser;
  Info.Price := APrice;
  Info.Desc  := ADesc;
  FJobs := FJobs + [Info];

  Card := TRectangle.Create(ScrollBox1);
  Card.Parent := ScrollBox1;
  Card.Align := TAlignLayout.Top;
  Card.Height := 110;
  Card.Margins.Rect := TRectF.Create(8, 8, 8, 0);
  Card.Padding.Rect := TRectF.Create(12, 8, 12, 8);
  Card.Fill.Color := $FF2F5233;
  Card.Stroke.Kind := TBrushKind.None;
  Card.XRadius := 10;
  Card.YRadius := 10;
  Card.Position.Y := -1;
  Card.Tag := High(FJobs);          // index of this job in FJobs
  Card.HitTest := True;
  Card.OnClick := JobCardClick;

  MakeLabel(Card, ATitle, 22, TAlignLayout.Top, 34);
  MakeLabel(Card, AUser, 13, TAlignLayout.Top, 20);
  MakeLabel(Card, APrice, 14, TAlignLayout.Bottom, 22);
end;

procedure THomeForm.GoToMap;
begin
  if MapForm = nil then
    MapForm := TMapForm.Create(Application);

  MapForm.Show;
  Self.Hide;
end;

procedure THomeForm.addJobBtnClick(Sender: TObject);
begin
  userLayout.Visible := False;
  jobLayout.Visible := True;
end;

procedure THomeForm.JobCardClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := (Sender as TControl).Tag;
  if (Idx < 0) or (Idx > High(FJobs)) then
    Exit;

  FSelectedJobID := FJobs[idx].ID;

  jobTitle.Text      := FJobs[Idx].Title;
  jobGiverName.Text  := FJobs[Idx].User;
  jobPrice.Text      := FJobs[Idx].Price;
  jobDescText.Text   := FJobs[Idx].Desc;

  userLayout.Visible := False;
  jobLayout.Visible  := False;
  jobDescLayout.Visible := True;

  btnDeleteJob.Visible :=
    FJobs[Idx].User = CurrentUserName;
end;

procedure THomeForm.buttonBackDescClick(Sender: TObject);
begin
  jobDescLayout.Visible := False;
  userLayout.Visible := True;
end;

procedure THomeForm.SaveJobToDB(
  const ATitle, APrice, ADesc: string);
begin
  with MPDBDM.KorisnikQuery do
  begin
    Close;
    SQL.Clear;
    SQL.Text :=
      'INSERT INTO POSLOVI (ID_KOR, NASLOV, CENA, OPIS) ' +
      'VALUES (:id, :naslov, :cena, :opis)';

    ParamByName('id').AsString := CurrentUserID;
    ParamByName('naslov').AsString := ATitle;
    ParamByName('cena').AsString := APrice;
    ParamByName('opis').AsString := ADesc;

    ExecSQL;
    Close;
  end;
end;

procedure THomeForm.LoadJobsFromDB;
begin
  FJobs := [];

  ScrollBox1.Content.DeleteChildren;

  with MPDBDM.KorisnikQuery do
  begin
    Close;
    SQL.Clear;
    SQL.Text :=
    'SELECT P.ID, P.NASLOV, P.CENA, P.OPIS, K.IME, K.PREZIME ' +
    'FROM POSLOVI P ' +
    'JOIN KORISNIK K ON P.ID_KOR = K.ID ' +
    'ORDER BY P.DATUM_KREIRANJA DESC';

    Open;

    while not Eof do
    begin
      AddJobCard(
        FieldByName('NASLOV').AsString,
        FieldByName('IME').AsString + ' ' +
        FieldByName('PREZIME').AsString,
        FieldByName('CENA').AsString,
        FieldByName('OPIS').AsString,
        FieldByName('ID').AsInteger
      );

      Next;
    end;

    Close;
  end;
end;

procedure THomeForm.DeleteJobFromDB(AID: Integer);
begin
  with MPDBDM.KorisnikQuery do
  begin
    Close;
    SQL.Clear;

    SQL.Text :=
      'DELETE FROM POSLOVI ' +
      'WHERE ID = :id AND ID_KOR = :korisnik';

    ParamByName('id').AsInteger := AID;
    ParamByName('korisnik').AsString := CurrentUserID;

    ExecSQL;
    Close;
  end;
end;

procedure THomeForm.btnDeleteJobClick(Sender: TObject);
begin
  if FSelectedJobID <= 0 then
    Exit;

  DeleteJobFromDB(FSelectedJobID);

  FSelectedJobID := 0;

  jobDescLayout.Visible := False;
  userLayout.Visible := True;

  LoadJobsFromDB;

  ShowMessage('Posao je uspešno obrisan.');
end;

end.
