"""Build a machine-wide x64 MSI from the electron-builder staging folder using wixl."""
import json
import subprocess
import uuid
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, ElementTree

root = Path(__file__).resolve().parent.parent
version = json.loads((root / 'package.json').read_text())['version']
out = root / 'release'
stage = out / 'win-unpacked'
assert (stage / 'Markoder 2.exe').is_file()
upgrade = uuid.UUID('DCE193BE-98A9-5BEF-ABC4-1CB662F8F439')
wix = Element('Wix', xmlns='http://schemas.microsoft.com/wix/2006/wi')
product = SubElement(wix, 'Product', Id='*', Name='Markoder 2', Version=version, Language='1033',
                     Manufacturer='Nono (Noncent)', UpgradeCode=str(upgrade))
SubElement(product, 'Package', InstallerVersion='500', Compressed='yes', InstallScope='perMachine')
SubElement(product, 'MajorUpgrade', DowngradeErrorMessage='A newer Markoder 2 is already installed.')
SubElement(product, 'Media', Id='1', Cabinet='studio.cab', EmbedCab='yes')
target = SubElement(product, 'Directory', Id='TARGETDIR', Name='SourceDir')
SubElement(target, 'Directory', Id='ProgramMenuFolder')
program = SubElement(target, 'Directory', Id='ProgramFiles64Folder')
app = SubElement(program, 'Directory', Id='INSTALLDIR', Name='Markoder 2')
feature = SubElement(product, 'Feature', Id='Main', Title='Markoder 2', Level='1')
def populate(parent, folder):
    for item in sorted(folder.iterdir()):
        key = uuid.uuid5(upgrade, item.relative_to(stage).as_posix())
        if item.is_dir():
            populate(SubElement(parent, 'Directory', Id='D'+key.hex, Name=item.name), item)
            continue
        component = SubElement(parent, 'Component', Id='C'+key.hex, Guid=str(key), Win64='yes')
        binary = SubElement(component, 'File', Id='F'+key.hex, Name=item.name,
                            Source=item.relative_to(out).as_posix(), KeyPath='yes')
        if item.name == 'Markoder 2.exe':
            SubElement(binary, 'Shortcut', Id='StartMenu', Directory='ProgramMenuFolder',
                       Name='Markoder 2', WorkingDirectory='INSTALLDIR', Advertise='yes')
        SubElement(feature, 'ComponentRef', Id='C'+key.hex)
populate(app, stage)
ElementTree(wix).write(out / 'studio.wxs', encoding='utf-8', xml_declaration=True)
subprocess.run(['wixl', '-a', 'x64', '-o', f'Markoder-{version}-win-x64.msi', 'studio.wxs'],
               cwd=out, check=True)
