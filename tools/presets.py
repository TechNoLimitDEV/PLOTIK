"""Regenerate minimal Godot export presets for official 4.5.1 templates."""
from pathlib import Path
for project,title,app in [('game','PLOTIK','plotik'),('launcher','PLOTIK Launcher','launcher')]:
    presets=[]
    for i,platform in enumerate(('Windows Desktop','macOS','Linux')):
        presets.append(f'''[preset.{i}]
name="{platform}"
platform="{platform}"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="test_*.gd"
export_path=""
script_export_mode=2
[preset.{i}.options]
binary_format/embed_pck=true
binary_format/architecture="{"universal" if i==1 else "x86_64"}"
application/name="{title}"
application/bundle_identifier="org.technolimitdev.{app}"
application/short_version="0.1.0"
application/version="0.1.0"
application/modify_resources=false
codesign/codesign=0
debug/export_console_wrapper=0
''')
    Path(project,'export_presets.cfg').write_text('\n'.join(presets))
