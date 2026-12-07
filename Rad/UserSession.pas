unit UserSession;

interface

var
  CurrentUserID: string;
  CurrentUserName: string;
  CurrentUserAddress: string;   // e.g. "Kosovska 8, Kragujevac"
  UserHasLocation: Boolean;     // cached lookup result
  UserLat, UserLon: Double;

implementation

end.
