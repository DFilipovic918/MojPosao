unit Map;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  System.Variants, System.Sensors, System.Sensors.Components,
  System.Permissions,
  {$IFDEF ANDROID}
  Androidapi.Helpers, Androidapi.JNI.Os,
  {$ENDIF}
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,
  FMX.WebBrowser, System.Net.HttpClient, System.NetEncoding, System.JSON,
  System.Threading;

type
  TMapForm = class(TForm)
    WebBrowser1: TWebBrowser;
    LocationSensor1: TLocationSensor;

    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure LocationSensor1LocationChanged(
      Sender: TObject;
      const OldLocation, NewLocation: TLocationCoord2D
    );

  private
    FGoingBack: Boolean;
    FHavePos: Boolean;
    FLat, FLon: Double;
    procedure LoadMap;
    procedure StartTracking;
    procedure UpdateMapLocation(Latitude, Longitude: Double);
    procedure locateAddress;
    procedure GoBack;
    function JobsHtml: string;
    procedure WebBrowser1ShouldStartLoadWithRequest(ASender: TObject;
      const URL: string);
  public
  end;

var
  MapForm: TMapForm;

implementation

{$R *.fmx}

uses
  {$IFDEF MSWINDOWS}
  System.Win.Registry, Winapi.Windows,
  {$ENDIF}
  Home, UserSession;

{$IFDEF MSWINDOWS}
procedure SetBrowserEmulation;
var
  Reg: TRegistry;
begin
  Reg := TRegistry.Create(KEY_SET_VALUE);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey(
      'Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION',
      True) then
    begin
      Reg.WriteInteger(ExtractFileName(ParamStr(0)), 11001);
      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;
{$ENDIF}

// Makes text safe to put inside HTML
function HtmlEsc(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
end;

// Makes text safe to put inside a double-quoted JavaScript string
function JsString(const S: string): string;
begin
  Result := StringReplace(S, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
  Result := StringReplace(Result, #13, '', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '\n', [rfReplaceAll]);
end;

procedure TMapForm.FormCreate(Sender: TObject);
begin
  FGoingBack := False;
  WebBrowser1.OnShouldStartLoadWithRequest := WebBrowser1ShouldStartLoadWithRequest;
end;

function TMapForm.JobsHtml: string;
var
  I: Integer;
  Info: TJobInfo;
begin
  Result := '';
  if Assigned(HomeForm) then
    for I := High(HomeForm.Jobs) downto 0 do   // newest first
    begin
      Info := HomeForm.Jobs[I];
      if not SameText(Info.User, CurrentUserName) then
        Continue;
      Result := Result +
        '<div class="job">' +
        '<b>' + HtmlEsc(Info.Title) + '</b><br>' +
        HtmlEsc(Info.User) + '<br>' +
        '<span class="price">' + HtmlEsc(Info.Price) + '</span>' +
        '</div>';
    end;

  if Result = '' then
    Result := '<div class="empty">Nemate objavljenih oglasa.</div>';
end;

procedure TMapForm.FormShow(Sender: TObject);
begin
  FGoingBack := False;
  WebBrowser1.OnShouldStartLoadWithRequest := WebBrowser1ShouldStartLoadWithRequest;

  FHavePos := UserHasLocation;   // reuse the cached lookup if there is one
  FLat := UserLat;
  FLon := UserLon;

  TThread.ForceQueue(nil,
    procedure
    begin
      if Assigned(MapForm) then
      begin
        LoadMap;
        if not UserHasLocation then
          LocateAddress;   // looks the street up once per login
      end;
    end, 300);
end;

function LoadResText(const AName: string): string;
var
  RS: TResourceStream;
  SS: TStringStream;
begin
  RS := TResourceStream.Create(HInstance, AName, RT_RCDATA);
  try
    SS := TStringStream.Create('', TEncoding.UTF8);
    try
      SS.CopyFrom(RS, 0);
      Result := SS.DataString;
    finally
      SS.Free;
    end;
  finally
    RS.Free;
  end;
end;

procedure TMapForm.LoadMap;
var
  HTML, InitJs: string;
  FS: TFormatSettings;
begin
  FS := TFormatSettings.Create;
  FS.DecimalSeparator := '.';

  InitJs := '';
  if FHavePos then
    InitJs := 'setUserLocation(' + FloatToStr(FLat, FS) + ',' +
      FloatToStr(FLon, FS) + ');';

  HTML :=
    '<!DOCTYPE html>' +
    '<html>' +
    '<head>' +
    '<meta http-equiv="X-UA-Compatible" content="IE=edge">' +
    '<meta name="viewport" content="width=device-width, initial-scale=1.0">' +
    '<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/leaflet@1.9.4/dist/leaflet.css"/>' +
    '<script src="https://cdn.jsdelivr.net/npm/leaflet@1.9.4/dist/leaflet.js"></script>' +
    '<style>' +
    'html, body, #map { height:100%; width:100%; margin:0; padding:0; }' +
    '.btn { background:#2F5233; color:#fff; font:bold 15px sans-serif;' +
    ' padding:10px 14px; border-radius:8px; cursor:pointer;' +
    ' box-shadow:0 1px 5px rgba(0,0,0,.4); }' +
    '#panel { display:none; position:absolute; left:0; right:0; bottom:84px;' +
    ' max-height:40%; overflow-y:auto; background:#14261C; z-index:1000;' +
    ' padding:6px 8px 10px 8px; box-sizing:border-box; }' +
    '.job { background:#2F5233; color:#fff; border-radius:10px;' +
    ' padding:10px 12px; margin:6px 0; font:13px sans-serif; }' +
    '.job b { font-size:18px; }' +
    '.price { font-size:14px; }' +
    '.empty { color:#fff; font:16px sans-serif; padding:14px; }' +
    '#nav { position:absolute; left:50%; bottom:14px; margin-left:-80px;' +
    ' width:160px; height:60px; background:#2F5233; border-radius:30px;' +
    ' z-index:1100; box-shadow:0 2px 8px rgba(0,0,0,.5); }' +
    '.nbtn { position:absolute; top:7px; width:46px; height:46px; cursor:pointer; }' +
    '.nbtn svg { width:46px; height:46px; display:block; }' +
    '#navList { left:16px; }' +
    '#navMap { right:16px; }' +
    '</style>' +
    '</head>' +
    '<body>' +
    '<div id="map"></div>' +
    '<div id="panel"></div>' +
        '<div id="nav">' +
    '<div class="nbtn" id="navList">' + LoadResText('NAV_LIST') + '</div>' +
    '<div class="nbtn" id="navMap">' + LoadResText('NAV_MAP') + '</div>' +
    '</div>' +
    '<script>' +

    'var map = L.map("map").setView([44.0165, 20.9114], 7);' +

    'L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {' +
    'maxZoom: 19,' +
    'attribution: "&copy; OpenStreetMap contributors"' +
    '}).addTo(map);' +

    'var marker = null;' +
    'var first = true;' +
    'var jobsHtml = "' + JsString(JobsHtml) + '";' +

    // Send a message to Delphi
    'function notifyDelphi(msg) {' +
    'var f = document.createElement("iframe");' +
    'f.style.display = "none";' +
    'f.src = "delphi://" + msg;' +
    'document.body.appendChild(f);' +
    'setTimeout(function() { document.body.removeChild(f); }, 300);' +
    '}' +

    // Job list panel at the bottom
    'var panel = document.getElementById("panel");' +
    'panel.innerHTML = jobsHtml;' +
    'function toggleJobs() {' +
    'panel.style.display = (panel.style.display === "block") ? "none" : "block";' +
    '}' +

    // "Moji oglasi" button (top right)
    'var jobsCtl = L.control({position: "topright"});' +
    'jobsCtl.onAdd = function() {' +
    'var d = L.DomUtil.create("div", "btn");' +
    'd.innerHTML = "Moji oglasi";' +
    'L.DomEvent.disableClickPropagation(d);' +
    'd.onclick = toggleJobs;' +
    'return d;' +
    '};' +
    'jobsCtl.addTo(map);' +

    // Back button (below the zoom buttons, top left)
        // Left nav button goes back, right one does nothing yet
    'document.getElementById("navList").onclick = function() { notifyDelphi("back"); };' +
    'document.getElementById("navMap").onclick = function() { };' +

    // Called from Delphi with the GPS position
    'function setUserLocation(lat, lon) {' +
    'if (marker !== null) {' +
    'marker.setLatLng([lat, lon]);' +
    '} else {' +
    'marker = L.marker([lat, lon]).addTo(map);' +
    'marker.bindPopup(jobsHtml, {maxHeight: 250, minWidth: 220});' +
    '}' +
    'if (first) { map.setView([lat, lon], 15); first = false; }' +
    '}' +  InitJs +   'document.title = "marker=" + (marker !== null);' +

    '</script>' +
    '</body>' +
    '</html>';
  WebBrowser1.LoadFromStrings(HTML, 'https://localhost/');
end;

procedure TMapForm.WebBrowser1ShouldStartLoadWithRequest(ASender: TObject;
  const URL: string);
begin
  if URL.StartsWith('delphi://back') then
    TThread.ForceQueue(nil,
      procedure
      begin
        if Assigned(MapForm) then
          GoBack;
      end);
end;

procedure TMapForm.GoBack;
begin
  FGoingBack := True;
  if Assigned(HomeForm) then
    HomeForm.Show;
  Close;
end;

procedure TMapForm.FormKeyUp(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  // Android back button
  if Key = vkHardwareBack then
  begin
    Key := 0;
    GoBack;
  end;
end;

procedure TMapForm.StartTracking;
begin
  {$IFDEF ANDROID}
  PermissionsService.RequestPermissions(
    [JStringToString(TJManifest_permission.JavaClass.ACCESS_FINE_LOCATION),
     JStringToString(TJManifest_permission.JavaClass.ACCESS_COARSE_LOCATION)],
    procedure(const APermissions: TClassicStringDynArray;
              const AGrantResults: TClassicPermissionStatusDynArray)
    begin
      if (Length(AGrantResults) > 0) and
         (AGrantResults[0] = TPermissionStatus.Granted) then
        LocationSensor1.Active := True
      else
        ShowMessage('Location permission denied.');
    end);
  {$ELSE}
  LocationSensor1.Active := True;
  {$ENDIF}
end;

procedure TMapForm.LocationSensor1LocationChanged(
  Sender: TObject;
  const OldLocation, NewLocation: TLocationCoord2D);
begin
  ShowMessage(Format('%.5f, %.5f', [NewLocation.Latitude, NewLocation.Longitude]));
  FLat := NewLocation.Latitude;
  FLon := NewLocation.Longitude;

  {$IFDEF MSWINDOWS}
  if not FHavePos then
  begin
    FHavePos := True;
    LoadMap;            // reload once with the position built into the page
  end
  else
    UpdateMapLocation(FLat, FLon);
  {$ELSE}
  FHavePos := True;
  UpdateMapLocation(FLat, FLon);   // works normally in Android's WebView
  {$ENDIF}
end;

procedure TMapForm.UpdateMapLocation(Latitude, Longitude: Double);
var
  FS: TFormatSettings;
begin
  FS := TFormatSettings.Create;
  FS.DecimalSeparator := '.';

  WebBrowser1.EvaluateJavaScript(
    'setUserLocation(' + FloatToStr(Latitude, FS) + ',' +
    FloatToStr(Longitude, FS) + ');');
end;

procedure TMapForm.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  LocationSensor1.Active := False;
  Action := TCloseAction.caFree;

  if FGoingBack then
  begin
    if Assigned(HomeForm) then
      HomeForm.Show;
  end
  else
    Application.Terminate;   // closed with the X
end;

procedure TMapForm.FormDestroy(Sender: TObject);
begin
  MapForm := nil;
end;


procedure TMapForm.LocateAddress;
var
  Query: string;
begin
  Query := Trim(CurrentUserAddress);


  if Query = '' then
  begin
    ShowMessage('ERROR: Address is empty.');
    Exit;
  end;

  TTask.Run(
    procedure
    var
      Http: THTTPClient;
      Resp: IHTTPResponse;
      JsonValue: TJSONValue;
      Arr: TJSONArray;
      Item: TJSONObject;
      Lat, Lon: Double;
      Ok: Boolean;
      ErrorMessage: string;
      ResponseText: string;
    begin
      Ok := False;
      ErrorMessage := 'No matching address found.';
      ResponseText := '';
      Lat := 0;
      Lon := 0;

      try
        Http := THTTPClient.Create;
        try
          Http.UserAgent := 'MojPosao/1.0';
          Http.ConnectionTimeout := 15000;
          Http.ResponseTimeout := 15000;

          Resp := Http.Get(
            'https://nominatim.openstreetmap.org/search?format=json&limit=1&q=' +
            TNetEncoding.URL.Encode(Query + ', Srbija')
          );

          ResponseText := Resp.ContentAsString;

          if Resp.StatusCode <> 200 then
          begin
            ErrorMessage := 'HTTP status: ' +
              IntToStr(Resp.StatusCode);
          end
          else
          begin
            JsonValue := TJSONObject.ParseJSONValue(ResponseText);

            try
              if not (JsonValue is TJSONArray) then
              begin
                ErrorMessage := 'Invalid JSON response.';
              end
              else
              begin
                Arr := JsonValue as TJSONArray;

                if Arr.Count = 0 then
                begin
                  ErrorMessage := 'Nominatim returned no results.';
                end
                else
                begin
                  Item := Arr.Items[0] as TJSONObject;

                  Lat := StrToFloat(
                    Item.GetValue<string>('lat'),
                    TFormatSettings.Invariant
                  );

                  Lon := StrToFloat(
                    Item.GetValue<string>('lon'),
                    TFormatSettings.Invariant
                  );

                  Ok := True;
                end;
              end;
            finally
              JsonValue.Free;
            end;
          end;

        finally
          Http.Free;
        end;

      except
        on E: Exception do
        begin
          ErrorMessage := E.ClassName + ': ' + E.Message;
        end;
      end;

      TThread.Queue(nil,
        procedure
        begin
          if not Assigned(MapForm) then Exit;

          if Ok then
          begin
            FLat := Lat;
            FLon := Lon;
            FHavePos := True;

            UserLat := Lat;
            UserLon := Lon;
            UserHasLocation := True;

            LoadMap;
          end
          else
          begin
            ShowMessage(
              'LOOKUP FAILED' + sLineBreak +
              ErrorMessage + sLineBreak + sLineBreak +
              'Address: ' + Query + sLineBreak + sLineBreak +
              'Server response:' + sLineBreak +
              Copy(ResponseText, 1, 500)
            );
          end;
        end);
    end);
end;




initialization
  {$IFDEF MSWINDOWS}
  SetBrowserEmulation;
  {$ENDIF}

end.
