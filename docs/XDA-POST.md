<h1>OrangeFox Recovery Project — R12.0 STABLE</h1>
<p><b>UNOFFICIAL | Unified Landscape Split-Pane Tablet UI Build</b></p>

<p><b>Target Devices:</b> <code>ruan</code> &amp; <code>dizi</code> (Single Unified Build)</p>
<ul>
  <li><b>RUAN:</b> Redmi Pad Pro 5G / POCO Pad 5G</li>
  <li><b>DIZI:</b> Redmi Pad Pro (Wi-Fi) / POCO Pad</li>
</ul>

<hr>

<h2>Downloads (Latest Release: <code>v1.0.4</code>)</h2>
<ul>
  <li><b>GitHub Release Page:</b> <a href="https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/tag/v1.0.4">OrangeFox v1.0.4</a></li>
  <li><b>Recovery Image (<code>.img</code>):</b> <a href="https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/download/v1.0.4/OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.img">OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.img</a></li>
  <li><b>Flashable Zip (<code>.zip</code>):</b> <a href="https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/download/v1.0.4/OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.zip">OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.zip</a></li>
</ul>
<p><i>Single unified package auto-detects <code>ruan</code> (5G) vs <code>dizi</code> (Wi-Fi) and Redmi/POCO branding at boot. Flashing via the <code>.zip</code> automatically reboots back into the newly flashed recovery.</i></p>

<blockquote>
  <p><b>Disclaimer:</b> Your warranty is now void. Unlocking the bootloader breaks the verified boot chain. I am not responsible for bricked devices, lost data, or anything else that happens to your tablet. Always back up your important files to a PC, MicroSD, or USB-OTG drive before flashing.</p>
</blockquote>

<hr>

<h2>Key Highlights &amp; Changes</h2>
<ul>
  <li><b>2560×1600 Landscape Split-Pane Tablet UI (<code>3360×2100</code>, <code>0.762×</code> scale):</b>
    <ul>
      <li>Left pane for file browser, backups, wipe, menu, and settings; right pane for the live OrangeFox console with the <b>Files / Backups / Wipe / Menu</b> dock and <b>Nougat 3-button navigation bar</b> cleanly positioned underneath.</li>
      <li>Full-width landscape <b>Terminal + Keyboard</b> and full-width <b>Lockscreen</b> layout.</li>
      <li>Minimal native <b>Dark theme</b> by default, <b>IST (<code>+05:30</code> Asia/Kolkata)</b> timezone, <b>Gesture Navigation OFF</b>, <b>Force Fast Charge</b> enabled, and <b>Reflash OrangeFox after ROM flash</b> enabled by default.</li>
      <li>Clean console banner displaying <code>[Git Release]: v1.0.x</code> right under <code>[Build date]</code>.</li>
    </ul>
  </li>
  <li><b>Full-Width Status Bar &amp; Rounded Quick Settings Panel:</b>
    <ul>
      <li>Status bar displays <code>CPU Temp  |  RAM Usage</code> (left), <code>12-hr Clock + Full Date</code> (center), and <code>Active Slot  |  Codename  |  Battery %</code> with amber charging bolt (right).</li>
      <li>Tap or swipe down anywhere on the status bar to open the rounded <b>Quick Settings</b> overlay: <b>MTP Storage</b>, <b>Terminal</b>, <b>Mount</b>, <b>Flashlight</b>, <b>Logcat</b>, <b>Screenshot</b>, <b>Reboot</b>, <b>Settings</b>, full-width <b>Brightness</b> slider, and a bottom close pill.</li>
    </ul>
  </li>
  <li><b>Unified <code>ruan</code> / <code>dizi</code> Hardware &amp; Kernel Compatibility:</b>
    <ul>
      <li>Works on both <b>stock Android 14/15/16 (5.10)</b> and <b>custom 6.6 kernels</b> (<code>vendor/lib/modules/&lt;major.minor&gt;</code>).</li>
      <li>Boot-time <code>set-device-codename.sh</code> sets <code>ro.product.device</code> / <code>ro.build.product</code> / <code>ro.twrp.device</code> to <code>ruan</code> or <code>dizi</code> so AnyKernel3 and ROM OTA asserts pass cleanly.</li>
    </ul>
  </li>
  <li><b>Decryption, Charging, Thermal, Storage &amp; USB:</b>
    <ul>
      <li><b>FBE v2 + Metadata decryption</b> (<code>KeyMint / Keymaster 4.1</code>, <code>gatekeeper</code>, <code>qseecomd</code>).</li>
      <li><b>USB-PD Charging &amp; Battery Status:</b> ADSP charger helper + <code>health-hal-2-1</code> restart.</li>
      <li><b>CPU Temperature:</b> Automatic thermal zone linking for live status bar readings.</li>
      <li><b>USB-OTG, ADB, MTP &amp; MicroSD:</b> Clean <code>/external_sd</code> (<code>mmcblk1p1</code>) and <code>/usb_otg</code> (<code>sdg1</code> / <code>/dev/block/usb_otg</code>) mounting, plus <code>usb-rebind.sh</code> for reliable ADB/MTP.</li>
    </ul>
  </li>
  <li><b>Wipe, Fox Addons &amp; Diagnostics:</b>
    <ul>
      <li><b>Wipe → Partitions:</b> Includes <code>Dalvik / ART Cache</code>, <code>Metadata</code>, <code>Data</code>, <code>Internal Storage</code>, <b>Speed Up Device</b>, <code>Micro SDCard</code>, and <code>USB-Storage</code>.</li>
      <li><b>Fox Addons → Miscellaneous:</b> Single-page layout with <b>Remove FRP</b>, <b>Remove Lockscreen Password</b>, and <b>Speed Up Device</b> (with Swipe-to-Confirm and live console output), plus <b>KernelSU / KernelSU Next / SukiSU Ultra</b> installers.</li>
      <li><b>Efficient Logcat Triage (<code>dump-fox-logs.sh</code>):</b> Saves <code>summary.txt</code> (errors/denials overview), <code>logcat-all.txt</code>, <code>dmesg.txt</code>, <code>recovery.log</code>, <code>pstore/</code>, and <code>state/</code> (<code>getprop</code>, <code>mounts</code>, <code>df</code>, <code>ps</code>, <code>lsmod</code>) to <code>/sdcard/Fox/logs/fox-logs-&lt;timestamp&gt;/</code>.</li>
    </ul>
  </li>
</ul>

<hr>

<h2>Installation</h2>

<h3>From Fastboot</h3>
<pre><code>fastboot flash recovery OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.img
fastboot reboot recovery</code></pre>

<h3>From Existing Recovery</h3>
<ol>
  <li>Download <code>OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.zip</code>.</li>
  <li>Flash it in your current recovery — it will flash <code>recovery.img</code> to your recovery partition(s) and <b>automatically reboot into OrangeFox</b>.</li>
</ol>

<hr>

<h2>Device Specifications &amp; Notes</h2>
<table>
  <tr><th>Component</th><th>Details</th></tr>
  <tr><td><b>SoC / Platform</b></td><td>Qualcomm SM7435-AB Snapdragon 7s Gen 2 (<code>parrot</code>)</td></tr>
  <tr><td><b>Display</b></td><td>12.1" 2560×1600 (WQXGA), 120 Hz, NT36532</td></tr>
  <tr><td><b>Touch / Pen</b></td><td>Finger touch works; <code>NVTCapacitivePen</code> (<code>input6</code>) registers in kernel, active pen tip scanning requires Android's <code>mipp</code>/Bluetooth service</td></tr>
  <tr><td><b>Recovery Partition</b></td><td>100 MB (<code>104857600</code> bytes)</td></tr>
</table>

<hr>

<h2>Links &amp; Credits</h2>
<ul>
  <li><b>Maintainer:</b> Siddharth Sarkar (<code>Siddharth_Sarkar</code> / <code>@isiddharthsarkar</code>)</li>
  <li><b>Source Code (Device Tree):</b> <a href="https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi">Orangefox-Ruan-Dizi on GitHub</a></li>
  <li><b>All Releases:</b> <a href="https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases">GitHub Releases</a></li>
  <li><b>Base Recovery:</b> <a href="https://gitlab.com/OrangeFox">OrangeFox Recovery Project (<code>fox_12.1</code>)</a></li>
</ul>

<hr>
<ul>
  <li><b>Devices:</b> Redmi Pad Pro / POCO Pad (<code>dizi</code>) · Redmi Pad Pro 5G / POCO Pad 5G (<code>ruan</code>)</li>
  <li><b>Platform:</b> Qualcomm SM7435 (<code>parrot</code>)</li>
  <li><b>Status:</b> Stable (Unofficial)</li>
  <li><b>Current Version:</b> R12.0 (<code>v1.0.4</code>)</li>
  <li><b>Last Updated:</b> 2026-12-09</li>
</ul>
