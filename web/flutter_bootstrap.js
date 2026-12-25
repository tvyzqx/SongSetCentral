{{flutter_js}}
{{flutter_build_config}}
// Fallback fonts come from this server, not from Google (tool/web_fonts.py).
_flutter.loader.load({
  config: { fontFallbackBaseUrl: new URL("fonts/", document.baseURI).href },
});
