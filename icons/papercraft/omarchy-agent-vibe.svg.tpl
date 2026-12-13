<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>Mistral Vibe</title>
  <desc>Mistral's block M in a terminal window, as Omarchy's other agents sit in theirs, with hard shadows.</desc>
  <defs>
    <linearGradient id="main" x1="0" y1="0" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
    <!-- The M on its 7 by 5 grid; the hole is the gap under its middle stroke. -->
    <path id="logo" fill-rule="evenodd" d="M4 5V4h1V3H4v1H3v1H0V4h1V0h1v1h1v1h1V1h1V0h1v4h1v1zM3 3H2v1h1z"/>
  </defs>
  <g transform="translate(256 256) scale(1.2) translate(-256 -256)">
    <!-- The window; one hard shadow, as Hype's slides. -->
    <rect x="76" y="92" width="360" height="328" rx="22" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
    <rect x="76" y="92" width="360" height="328" rx="22" fill="{{ icon_body }}" stroke="{{ icon_edge }}" stroke-width="3"/>
    <g transform="translate(123 161) scale(38)">
      <use href="#logo" fill="{{ icon_shadow }}" transform="translate(0 0.2105)"/>
      <use href="#logo" fill="url(#main)"/>
    </g>
  </g>
</svg>
