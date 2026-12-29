<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>MKV Clean</title>
  <desc>A film frame in the main color with sprocket holes, a pale play mark and a subtitle card below it, each with a hard shadow.</desc>
  <defs>
    <linearGradient id="screen" x1="0" y1="0" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
  </defs>
  <g transform="translate(256 256) scale(1.2) translate(-256 -256)">
    <!-- The film frame; one hard shadow, as Hype's slides. -->
    <rect x="64" y="88" width="384" height="304" rx="34" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
    <rect x="64" y="88" width="384" height="304" rx="34" fill="url(#screen)"/>
    <!-- The perforations down the left edge. -->
    <g fill="{{ icon_shadow }}" opacity=".38">
      <rect x="92" y="122" width="24" height="38" rx="9"/>
      <rect x="92" y="182" width="24" height="38" rx="9"/>
      <rect x="92" y="242" width="24" height="38" rx="9"/>
    </g>
    <!-- The play mark in paper, raised with a hard shadow. -->
    <path d="M186 138L318 202Q328 207 318 212L186 276Q176 281 176 268V146Q176 133 186 138Z" fill="{{ icon_shadow }}" transform="translate(0 7)"/>
    <path d="M186 138L318 202Q328 207 318 212L186 276Q176 281 176 268V146Q176 133 186 138Z" fill="{{ icon_paper }}"/>
    <!-- The subtitle card laid over the bottom edge. -->
    <rect x="148" y="296" width="316" height="80" rx="22" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
    <rect x="148" y="296" width="316" height="80" rx="22" fill="{{ icon_paper }}"/>
    <rect x="180" y="318" width="252" height="14" rx="7" fill="{{ icon_ink }}"/>
    <rect x="180" y="344" width="164" height="14" rx="7" fill="{{ icon_ink }}" opacity=".6"/>
    <!-- A clean sparkle in the accent. -->
    <g transform="translate(404 116)">
      <path d="M0 -38Q5 -5 38 0Q5 5 0 38Q-5 5 -38 0Q-5 -5 0 -38Z" fill="{{ icon_shadow }}" transform="translate(0 6)"/>
      <path d="M0 -38Q5 -5 38 0Q5 5 0 38Q-5 5 -38 0Q-5 -5 0 -38Z" fill="{{ icon_mark }}"/>
    </g>
  </g>
</svg>
