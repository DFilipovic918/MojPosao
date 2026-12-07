unit Login;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs, BG, FMX.Objects,
  FMX.StdCtrls, FMX.Controls.Presentation, FMX.Edit, FMX.Layouts, MPDB, System.Hash, Profile, UserSession,
  Data.DB, Home;

type
  TLoginForm = class(TBaseForm)
    lytLogin: TLayout;
    lytRegister: TLayout;
    emailSpace: TEdit;
    passwordSpace: TEdit;
    btnShowLoginPass: TImage;
    loginButton: TCornerButton;
    regPasswordSpace: TEdit;
    btnShowRegPass: TImage;
    regButton: TCornerButton;
    regEmailSpace: TEdit;
    repeatPasswordSpace: TEdit;
    btnShowRepeatPass: TImage;
    rePassConfirm: TLabel;
    nameSpace: TEdit;
    surnameSpace: TEdit;
    phoneSpace: TEdit;
    buttonBack: TImage;
    question1: TLabel;
    lblRegister: TLabel;
    wrongCred: TLabel;
    addressSpace: TEdit;
    procedure regButtonClick(Sender: TObject);
    procedure buttonBackClick(Sender: TObject);
    procedure showLogin;
    procedure showRegister;
    procedure lblRegisterClick(Sender: TObject);
    procedure loginButtonClick(Sender: TObject);
    procedure LoadCurrentProfile;
    procedure GoToHome;
    procedure FormShow(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    function GenerateSalt(ALength: Integer = 16): string;
    function HashPassword(const APassword, ASalt: string): string;
    function VerifyPassword(const APassword, ASalt, AStoredHash: string): Boolean;
  public
    { Public declarations }
  end;

var
  LoginForm: TLoginForm;

implementation

{$R *.fmx}

procedure TLoginForm.FormCreate(Sender: TObject);
begin
  lytLogin.Visible := True;
  lytRegister.Visible := False;
end;

procedure TLoginForm.FormShow(Sender: TObject);
begin
  ShowLogin;
  lytLogin.Visible := True;
  lytRegister.Visible := False;
  wrongCred.Visible := False;
  rePassConfirm.Visible := False;
  passwordSpace.Text := '';
  regPasswordSpace.Text := '';
  repeatPasswordSpace.Text := '';
end;

procedure TLoginForm.ShowLogin;
begin
  lytRegister.Visible := False;
  lytLogin.Visible := True;
end;

procedure TLoginForm.ShowRegister;
begin
  lytLogin.Visible := False;
  lytRegister.Visible := True;
end;

procedure TLoginForm.lblRegisterClick(Sender: TObject);
begin
  ShowRegister;
end;

procedure TLoginForm.buttonBackClick(Sender: TObject);
begin
  ShowLogin;
end;

procedure TLoginForm.loginButtonClick(Sender: TObject);
var
  email, pass: string;
  StoredPlain, StoredHash, StoredSalt: string;
  UserID, UserIme: string;
begin
  email := Trim(emailSpace.Text);
  pass := Trim(passwordSpace.Text);

  wrongCred.Visible := False;

  with MPDBDM.KorisnikQuery do
  begin
    Close;
    SQL.Clear;
    SQL.Text :=
      'SELECT ID, Ime, Prezime, Adresa, "PASSWORD", PasswordHash, PasswordSalt ' +
      'FROM Korisnik ' +
      'WHERE Email = :email';

    ParamByName('email').AsString := email;
    Open;

    if IsEmpty then
    begin
      wrongCred.Visible := True;
      Exit;
    end;

    UserID := FieldByName('ID').AsString;
    UserIme := FieldByName('Ime').AsString;
    CurrentUserID   := UserID;
    CurrentUserName := UserIme + ' ' + FieldByName('Prezime').AsString;
    CurrentUserAddress := Trim(FieldByName('Adresa').AsString);
    UserHasLocation := False;   // force a fresh lookup for this user

    StoredPlain := Trim(FieldByName('PASSWORD').AsString);
    StoredHash := Trim(FieldByName('PasswordHash').AsString);
    StoredSalt := Trim(FieldByName('PasswordSalt').AsString);

    if (Length(StoredHash) = 64) and (Length(StoredSalt) = 32) then
    begin
      if VerifyPassword(pass, StoredSalt, StoredHash) then
      begin
        GoToHome;
        Exit;
      end;
    end;

    if (StoredPlain <> '') and (StoredPlain = pass) then
    begin
      GoToHome;
      Exit;
    end;

    ShowMessage(
  'Input pass = [' + pass + ']' + sLineBreak +
  'Salt = [' + StoredSalt + ']' + sLineBreak +
  'StoredHash = [' + StoredHash + ']' + sLineBreak +
  'CalcHash = [' + HashPassword(pass, StoredSalt) + ']' + sLineBreak +
  'HashLen = ' + IntToStr(Length(StoredHash)) + sLineBreak +
  'SaltLen = ' + IntToStr(Length(StoredSalt))
);

    wrongCred.Visible := True;
  end;
end;

procedure TLoginForm.regButtonClick(Sender: TObject);
var
  email, pass, repass, ime, prezime: string;
  telefon: Integer;
  Salt, PassHash: string;
begin
  ime := Trim(nameSpace.Text);
  prezime := Trim(surnameSpace.Text);
  email := Trim(regEmailSpace.Text);
  pass := Trim(regPasswordSpace.Text);
  repass := Trim(repeatPasswordSpace.Text);

  if not TryStrToInt(Trim(phoneSpace.Text), telefon) then
  begin
    ShowMessage('Unesite validan broj telefona.');
    Exit;
  end;

  if repass <> pass then
  begin
    rePassConfirm.Visible := True;
    Exit;
  end;

  Salt := GenerateSalt;
  PassHash := HashPassword(pass, Salt);

  with MPDBDM.KorisnikQuery do
  begin
    Connection := MPDBDM.MPConnection1;
    Active := False;
    SQL.Clear;

    SQL.Text :=
    'INSERT INTO Korisnik ' +
    '(Ime, Prezime, Telefon, Email, Adresa, PasswordHash, PasswordSalt) ' +
    'VALUES (:ime, :prezime, :telefon, :email, :adresa, :passhash, :salt)';

    ParamByName('ime').AsString := ime;
    ParamByName('prezime').AsString := prezime;
    ParamByName('telefon').AsInteger := telefon;
    ParamByName('email').AsString := email;
    ParamByName('adresa').AsString := Trim(addressSpace.Text);

    ParamByName('passhash').DataType := ftString;
    ParamByName('passhash').Size := 64;
    ParamByName('salt').DataType := ftString;
    ParamByName('salt').Size := 32;

    ParamByName('passhash').AsString := PassHash;
    ParamByName('salt').AsString := Salt;

    ExecSQL;
  end;
  MPDBDM.KorisnikTable.Close;
  MPDBDM.KorisnikTable.Open;
  rePassConfirm.Visible := False;
  ShowLogin;

end;

function TLoginForm.GenerateSalt(ALength: Integer = 16): string;
const
  HexChars: PChar = '0123456789ABCDEF';
var
  I: Integer;
  B: Byte;
begin
  Result := '';
  for I := 1 to ALength do
  begin
    B := Random(256);
    Result := Result + HexChars[(B shr 4) and $F] + HexChars[B and $F];
  end;
end;

function TLoginForm.HashPassword(const APassword, ASalt: string): string;
begin
  Result := THashSHA2.GetHashString(APassword + ASalt);
end;

function TLoginForm.VerifyPassword(const APassword, ASalt, AStoredHash: string): Boolean;
begin
  Result := SameText(HashPassword(APassword, ASalt), AStoredHash);
end;

procedure TLoginForm.LoadCurrentProfile;
var
  Ime, Prezime, BrojTelefona, Adresa: string;

begin
    with MPDBDM.KorisnikQuery do
    begin
      Close;
      SQL.Clear;
      SQL.Text :=
        'SELECT Ime, Prezime, ProfilnaSlika, Telefon, Adresa ' +
        'FROM Korisnik ' +
        'WHERE ID = :id';
      ParamByName('id').AsString := CurrentUserID;
      Open;

      if not IsEmpty then
      begin
        Ime := FieldByName('Ime').AsString;
        Prezime := FieldByName('Prezime').AsString;
        BrojTelefona := FieldByName('Telefon').AsString;
        Adresa := FieldByName('Adresa').AsString;

        ProfileForm.userFullName.Text := Ime + ' ' + Prezime;
        ProfileForm.phoneLabel.Text :='Broj telefona: ' + BrojTelefona;
        ProfileForm.addressLabel.Text :='Adresa: ' + Adresa;

        ProfileForm.LoadBitmapFromBlobField(FieldByName('ProfilnaSlika'), ProfileForm.userPicture);
        ProfileForm.SyncProfilePicturesFromSource(ProfileForm.userPicture);
      end
      else
        ProfileForm.ClearAllProfilePictures;

      Close;
    end;
end;

procedure TLoginForm.GoToHome;
begin
  LoadCurrentProfile;

  if HomeForm = nil then
    HomeForm := THomeForm.Create(Application);

  HomeForm.LoadJobsFromDB;
  HomeForm.Show;
  Self.Hide;
end;

end.
