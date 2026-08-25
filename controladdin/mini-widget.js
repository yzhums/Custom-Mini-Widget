var controlContainer = document.getElementById('controlAddIn');
if (controlContainer) {
    controlContainer.innerHTML = '';
    var container = document.createElement('div');
    container.className = 'widget-container';
    container.innerHTML = `
        <div class="widget-card" onclick="window.open('https://wttr.in', '_blank')">
            <div class="widget-title">🌤️ WEATHER HUB</div>
            <div id="w-val" class="widget-value">Loading...</div>
            <div id="w-sub" class="widget-sub">Detecting location...</div>
        </div>
        <div class="widget-card" onclick="window.open('https://www.google.com/finance/quote/USD-JPY', '_blank')">
            <div class="widget-title">💱 FOREX (USD)</div>
            <div id="f-val" class="widget-value">Loading...</div>
            <div id="f-sub" class="widget-sub">CNY Equiv: ...</div>
        </div>
        <div class="widget-card" onclick="window.open('https://time.is/Los_Angeles', '_blank')">
            <div class="widget-title">🌎 GLOBAL TIME</div>
            <div id="t-val" class="widget-value">--:--</div>
            <div id="t-sub" class="widget-sub">Japan & LA</div>
        </div>
        <div class="widget-card" onclick="window.open('https://www.timeanddate.com/holidays/', '_blank')">
            <div class="widget-title">🎌 HOLIDAY RADAR</div>
            <div id="h-val" class="widget-value">Syncing...</div>
            <div id="h-sub" class="widget-sub">US & JP Live API</div>
        </div>
    `;
    controlContainer.appendChild(container);

    window.UpdateData = function (weatherText, forexText, cnyText) {
        var wVal = document.getElementById('w-val'), wSub = document.getElementById('w-sub');
        var fVal = document.getElementById('f-val'), fSub = document.getElementById('f-sub');
        var wParts = weatherText.split('|');

        if (wParts.length === 2) {
            wVal.innerText = wParts[0].trim();
            wSub.innerText = wParts[1].trim();
        } else {
            wVal.innerText = weatherText;
        }

        fVal.innerText = forexText;
        fSub.innerText = cnyText;
    };

    window.UpdateHolidayData = function (holidayText) {
        var hVal = document.getElementById('h-val'), hSub = document.getElementById('h-sub');
        var items = holidayText.split(';');
        var currentIndex = 0;

        function renderNext() {
            var parts = items[currentIndex].split('|');
            hVal.innerText = parts[0].trim();
            hSub.innerText = parts[1].trim();
            currentIndex = (currentIndex + 1) % items.length;
        }

        renderNext();
        setInterval(renderNext, 8000);
    };

    function updateGlobalClock() {
        var now = new Date();
        document.getElementById('t-val').innerText = now.toLocaleTimeString('en-US', { timeZone: 'Asia/Tokyo', hour12: false, hour: '2-digit', minute: '2-digit' }) + ' (JST)';
        document.getElementById('t-sub').innerText = 'Los Angeles: ' + now.toLocaleTimeString('en-US', { timeZone: 'America/Los_Angeles', hour12: false, hour: '2-digit', minute: '2-digit' });
    }

    updateGlobalClock();
    setInterval(updateGlobalClock, 1000);
    Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('AddInReady', []);
}