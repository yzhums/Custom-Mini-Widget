controladdin MiniWidgetAddIn
{
    RequestedHeight = 210;
    RequestedWidth = 400;
    HorizontalStretch = true;
    VerticalStretch = false;

    Scripts = 'mini-widget.js';
    StyleSheets = 'mini-widget.css';
    StartupScript = 'mini-widget.js';

    event AddInReady();
    procedure UpdateData(weatherText: Text; forexText: Text; cnyText: Text);
    procedure UpdateHolidayData(holidayText: Text);
}