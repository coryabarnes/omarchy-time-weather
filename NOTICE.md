The `clock/`, `elsewhen/` and `weather/` folders are copies of Omarchy's own
clock, Elsewhen world clock (by Jason Fried) and weather panels, both MIT
licensed, from /usr/share/omarchy/shell/plugins/panels/. They don't update
with Omarchy. What was changed in each Panel.qml:

- all three hand their content to the combined card (PanelSlot.qml) instead of
  opening a card of their own, save to this plugin's shell.json entry, and
  pass Tab to the combined widget;
- elsewhen: its bar button is gone, and saving also updates the host's
  settings;
- weather: today's high/low, chance of rain, sunrise and sunset beside the
  three stock readings, and a five-day forecast (weather/Model.js too).
- weather and elsewhen: every download is capped in size (`--max-filesize`),
  and the combined city lookup is capped as a whole.
