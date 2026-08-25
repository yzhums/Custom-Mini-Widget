page 50100 "Mini Widget CardPart"
{
    PageType = CardPart;
    ApplicationArea = All;

    layout
    {
        area(content)
        {
            usercontrol(WidgetControl; MiniWidgetAddIn)
            {
                ApplicationArea = All;

                trigger AddInReady()
                begin
                    UpdateAllWidgetData();
                end;
            }
        }
    }

    local procedure UpdateAllWidgetData()
    var
        Geolocation: Codeunit Geolocation;
        Latitude, Longitude : Decimal;
        WeatherText, ForexText, CnyText, HolidayText : Text;
        LastUpdatedText: Text;
        LastUpdated: DateTime;
    begin
        if IsolatedStorage.Get('WidgetCacheTime', LastUpdatedText) then
            if EVALUATE(LastUpdated, LastUpdatedText) then
                if CurrentDateTime - LastUpdated < 3600000 then begin
                    LoadFromCache(WeatherText, ForexText, CnyText, HolidayText);
                    SendToClient(WeatherText, ForexText, CnyText, HolidayText);
                    exit;
                end;

        if Geolocation.RequestGeolocation() then begin
            Geolocation.GetGeolocation(Latitude, Longitude);
            WeatherText := FetchWeather(Latitude, Longitude);
        end else
            WeatherText := 'Location Denied|--';

        FetchForex(ForexText, CnyText);
        HolidayText := FetchHolidays();

        SaveToCache(WeatherText, ForexText, CnyText, HolidayText);
        SendToClient(WeatherText, ForexText, CnyText, HolidayText);
    end;

    local procedure LoadFromCache(var W: Text; var F: Text; var C: Text; var H: Text)
    begin
        IsolatedStorage.Get('Weather', W);
        IsolatedStorage.Get('Forex', F);
        IsolatedStorage.Get('CNY', C);
        IsolatedStorage.Get('Holiday', H);
    end;

    local procedure SaveToCache(W: Text; F: Text; C: Text; H: Text)
    begin
        IsolatedStorage.Set('Weather', W, DataScope::User);
        IsolatedStorage.Set('Forex', F, DataScope::User);
        IsolatedStorage.Set('CNY', C, DataScope::User);
        IsolatedStorage.Set('Holiday', H, DataScope::User);
        IsolatedStorage.Set('WidgetCacheTime', FORMAT(CurrentDateTime), DataScope::User);
    end;

    local procedure SendToClient(W: Text; F: Text; C: Text; H: Text)
    begin
        CurrPage.WidgetControl.UpdateData(W, F, C);
        CurrPage.WidgetControl.UpdateHolidayData(H);
    end;

    local procedure FetchWeather(Lat: Decimal; Lon: Decimal): Text
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
        ResponseText: Text;
        JObj, JCurrent : JsonObject;
        JToken: JsonToken;
        Temp, ApparentTemp : Decimal;
        CityName, Url : Text;
    begin
        CityName := FetchCityName(Lat, Lon);
        if CityName = '' then
            CityName := 'Local Weather';

        Url := StrSubstNo('https://api.open-meteo.com/v1/forecast?latitude=%1&longitude=%2&current=temperature_2m,apparent_temperature', Format(Lat, 0, 1), Format(Lon, 0, 1));

        if not Client.Get(Url, Response) then
            exit('N/A|Weather Error');
        if not Response.IsSuccessStatusCode() then
            exit('N/A|Weather Error');

        Response.Content().ReadAs(ResponseText);
        if not JObj.ReadFrom(ResponseText) then
            exit('N/A|Weather Error');
        if not JObj.Get('current', JToken) then
            exit('N/A|Weather Error');

        JCurrent := JToken.AsObject();
        JCurrent.Get('temperature_2m', JToken);
        Temp := JToken.AsValue().AsDecimal();
        JCurrent.Get('apparent_temperature', JToken);
        ApparentTemp := JToken.AsValue().AsDecimal();

        exit(StrSubstNo('%1°C (Feels:%2°C)|%3', ROUND(Temp, 1), ROUND(ApparentTemp, 1), CityName));
    end;

    local procedure FetchCityName(Lat: Decimal; Lon: Decimal): Text
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
        ResponseText: Text;
        JObj: JsonObject;
        JToken: JsonToken;
        Url: Text;
    begin
        Url := StrSubstNo('https://nominatim.openstreetmap.org/reverse?format=json&lat=%1&lon=%2&zoom=10', Format(Lat, 0, 1), Format(Lon, 0, 1));
        Client.DefaultRequestHeaders().Add('User-Agent', 'BusinessCentralWidget/1.0');

        if not Client.Get(Url, Response) then exit('');
        if not Response.IsSuccessStatusCode() then exit('');

        Response.Content().ReadAs(ResponseText);
        if not JObj.ReadFrom(ResponseText) then exit('');
        if not JObj.Get('address', JToken) then exit('');

        JObj := JToken.AsObject();
        if JObj.Get('city', JToken) then exit(JToken.AsValue().AsText());
        if JObj.Get('town', JToken) then exit(JToken.AsValue().AsText());
        if JObj.Get('county', JToken) then exit(JToken.AsValue().AsText());
        if JObj.Get('state', JToken) then exit(JToken.AsValue().AsText());

        exit('');
    end;

    local procedure FetchForex(var ForexOut: Text; var CnyOut: Text)
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
        ResponseText: Text;
        JObj, JRates : JsonObject;
        JToken: JsonToken;
    begin
        ForexOut := '1 USD = -- JPY';
        CnyOut := 'CNY Equiv: --';

        if not Client.Get('https://open.er-api.com/v6/latest/USD', Response) then exit;
        if not Response.IsSuccessStatusCode() then exit;

        Response.Content().ReadAs(ResponseText);
        if not JObj.ReadFrom(ResponseText) then exit;
        if not JObj.Get('rates', JToken) then exit;

        JRates := JToken.AsObject();
        if JRates.Get('JPY', JToken) then
            ForexOut := StrSubstNo('1 USD = %1 JPY', ROUND(JToken.AsValue().AsDecimal(), 0.01));
        if JRates.Get('CNY', JToken) then
            CnyOut := StrSubstNo('CNY Equiv: %1', ROUND(JToken.AsValue().AsDecimal(), 0.01));
    end;

    local procedure FetchHolidays(): Text
    var
        HolidayList: List of [Text];
    begin
        CollectHolidaysForCountry('US', '🇺🇸', HolidayList);
        CollectHolidaysForCountry('JP', '🇯🇵', HolidayList);

        if HolidayList.Count() = 0 then
            exit('0 Days Left | No upcoming holidays');

        exit(FormatHolidayList(HolidayList));
    end;

    local procedure CollectHolidaysForCountry(CountryCode: Code[2]; Flag: Text; var HolidayList: List of [Text])
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
        ResponseText: Text;
        JArray: JsonArray;
        JToken: JsonToken;
        JObj: JsonObject;
        HolidayDate: Date;
        TodayDate: Date;
        DateStr, NameStr : Text;
        Url: Text;
    begin
        TodayDate := TODAY;
        Url := StrSubstNo('https://date.nager.at/api/v3/PublicHolidays/%1/%2', DATE2DMY(TodayDate, 3), CountryCode);

        if not Client.Get(Url, Response) then exit;
        if not Response.IsSuccessStatusCode() then exit;

        Response.Content().ReadAs(ResponseText);
        if not JArray.ReadFrom(ResponseText) then exit;

        foreach JToken in JArray do begin
            JObj := JToken.AsObject();
            JObj.Get('date', JToken);
            DateStr := JToken.AsValue().AsText();
            JObj.Get('localName', JToken);
            NameStr := JToken.AsValue().AsText();

            if EVALUATE(HolidayDate, DateStr) then
                if HolidayDate >= TodayDate then
                    HolidayList.Add(Format(HolidayDate - TodayDate) + ' Days Left | ' + Flag + ' ' + NameStr);
        end;
    end;

    local procedure FormatHolidayList(var HolidayList: List of [Text]): Text
    var
        Item: Text;
        Result: Text;
        Counter: Integer;
    begin
        Result := '';
        Counter := 0;
        foreach Item in HolidayList do begin
            if Result = '' then
                Result := Item
            else
                Result := Result + ';' + Item;

            Counter += 1;
            if Counter >= 6 then
                break;
        end;
        exit(Result);
    end;
}