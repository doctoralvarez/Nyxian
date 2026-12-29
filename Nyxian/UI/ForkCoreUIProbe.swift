/*
 SPDX-License-Identifier: LicenseRef-EPSL-1.1

 Copyright (C) 2025 - 2026 emexlab

 This file is part of Nyxian.

 Licensed under the emexLabs Public Source License, version 1.1
 (EPSL 1.1).

 Private use and modification are permitted under the license.
 Redistribution of source or binaries, modified or unmodified,
 requires prior written permission from emexLabs.

 External deployment is subject to the source-availability
 requirements and other conditions of the license.

 Provided "AS IS", without warranty, to the extent permitted by law.

 See LICENSE for the full license terms.
*/

/*
 Fork doctoralvarez/Nyxian — version 1.2.0
 Changelog:
  - 1.2.0 (2026-12-28 19:55 America/Mazatlan): ForkOnDeviceIcon: Config/AppIcon.png compiled into Config/AssetCatalog
    on this device with CoreUI's own writer (ForkCarWriter, tested on the Mac against actool: same keys, sizes and
    opaque flag), read back before it is kept. Set App Icon uses it first and the Mac only if it fails; the
    project menu has "Compile Icon on This Device" with the report. Needs proper testing.
  - 1.1.0 (2026-12-28 18:10 America/Mazatlan): it crashed on the iPhone. The list of other CoreUI classes walked
    objc_copyClassList, whose Swift array retains every class in the process, and a few runtime classes can't be
    retained (crash). It now reads only CoreUI's own class names as C strings (objc_copyImageNames +
    objc_copyClassNamesForImage), never touches class objects it didn't ask for, reads UIDevice on the main
    thread, doesn't dlopen CoreThemeDefinition (macOS only), and the report is written step by step, so a
    later crash still leaves what was found in CoreUI-check.txt.
  - 1.0.0 (2026-12-28 15:30 America/Mazatlan): step 1 of compiling Assets.car on the device (no Mac, no actool).
    actool writes asset catalogs with private classes of CoreUI (CSIGenerator, CSIBitmapWrapper,
    CUIMutableCommonAssetStorage...). This looks for them in the iPad's own CoreUI and lists every method with its
    type encoding, so the writer can be built against what iOS really has. Read only: nothing is called but
    the Objective-C runtime's lists. The report is saved as CoreUI-check.txt and offered to share / copy.
    Needs proper testing.
*/

import UIKit

enum ForkCoreUIProbe {
    /// Classes actool (and ThemeEngine-like tools) use to write .car files, and the ones that read them
    static let clases: [String] = [
        "CSIGenerator", "CSIBitmapWrapper", "CSIHelper", "CSIGenerator_Private",
        "CUIMutableCommonAssetStorage", "CUICommonAssetStorage", "CUIMutableStructuredThemeStore",
        "CUIStructuredThemeStore", "CUIRenditionKey", "CUIThemeRendition", "CUIThemeFacet",
        "CUICatalog", "CUINamedImage", "CUINamedLookup", "CUIMutableCatalog",
        "CUIShapeEffectPreset", "CUIPSDGradient", "CUIColor",
        "CUIThemeSchema", "CUIThemeSchemaEffectRendition", "CUIRenditionKeyFormat",
        "TDThemeDocument", "CTDAsset", "IBICImageSetRep"
    ]

    static let marcos: [String] = [
        "/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI"
    ]

    private static func metodos(_ cls: AnyClass, clase: Bool) -> [String] {
        let destino: AnyClass = clase ? (object_getClass(cls) ?? cls) : cls
        var n: UInt32 = 0
        guard let lista = class_copyMethodList(destino, &n) else { return [] }
        defer { free(lista) }
        var salida: [String] = []
        for i in 0..<Int(n) {
            let m = lista[i]
            let nombre = NSStringFromSelector(method_getName(m))
            let tipos = method_getTypeEncoding(m).map { String(cString: $0) } ?? "?"
            salida.append((clase ? "+ " : "- ") + nombre + "   " + tipos)
        }
        return salida.sorted()
    }

    private static func ivars(_ cls: AnyClass) -> [String] {
        var n: UInt32 = 0
        guard let lista = class_copyIvarList(cls, &n) else { return [] }
        defer { free(lista) }
        var salida: [String] = []
        for i in 0..<Int(n) {
            let v = lista[i]
            let nombre = ivar_getName(v).map { String(cString: $0) } ?? "?"
            let tipo = ivar_getTypeEncoding(v).map { String(cString: $0) } ?? "?"
            salida.append("  ivar " + nombre + "   " + tipo)
        }
        return salida
    }

    /// Class names of every loaded image whose path contains "CoreUI", read as C strings (no class objects)
    private static func nombresCoreUI() -> [String] {
        var salida: [String] = []
        var nImgs: UInt32 = 0
        // assigned to an optional so it compiles whether the SDK marks it optional or not
        let imgsOpt: UnsafeMutablePointer<UnsafePointer<CChar>>? = objc_copyImageNames(&nImgs)
        guard let imgs = imgsOpt else { return [] }
        defer { free(UnsafeMutableRawPointer(imgs)) }
        for i in 0..<Int(nImgs) {
            let ruta = String(cString: imgs[i])
            guard ruta.contains("CoreUI") else { continue }
            var n: UInt32 = 0
            let nombresOpt: UnsafeMutablePointer<UnsafePointer<CChar>>? = objc_copyClassNamesForImage(imgs[i], &n)
            guard let nombres = nombresOpt else { continue }
            for j in 0..<Int(n) {
                salida.append(String(cString: nombres[j]))
            }
            free(UnsafeMutableRawPointer(nombres))
        }
        return salida
    }

    /// The whole report (text); guardar is called after each part so a crash keeps what was found
    static func reporte(dispositivo: String, guardar: (String) -> Void) -> String {
        var l: [String] = []
        l.append("CoreUI check — Nyxian fork, \(Date())")
        l.append(dispositivo)
        for m in marcos {
            let h = dlopen(m, RTLD_NOW)
            l.append((h != nil ? "loaded  " : "MISSING ") + m)
        }
        var resumen: [String] = []
        var detalle: [String] = []
        for nombre in clases {
            guardar((l + ["", "Working on: " + nombre] + resumen).joined(separator: "\n"))
            guard let cls = NSClassFromString(nombre) else {
                resumen.append("  no   " + nombre)
                continue
            }
            let inst = metodos(cls, clase: false)
            let cl = metodos(cls, clase: true)
            let padre = class_getSuperclass(cls).map { NSStringFromClass($0) } ?? "-"
            resumen.append("  YES  " + nombre + " : " + padre + "  (" + String(inst.count) + " instance, " + String(cl.count) + " class methods)")
            detalle.append("")
            detalle.append("== " + nombre + " : " + padre)
            detalle.append(contentsOf: ivars(cls))
            detalle.append(contentsOf: cl)
            detalle.append(contentsOf: inst)
        }
        l.append("")
        l.append("Classes:")
        l.append(contentsOf: resumen)
        guardar(l.joined(separator: "\n"))
        // other CoreUI classes whose names say they write (Mutable, Generator, Writer)
        var otras: [String] = []
        let todasCoreUI = nombresCoreUI()
        for nombre in todasCoreUI {
            if nombre.contains("Mutable") || nombre.contains("Generator") || nombre.contains("Writer") || nombre.contains("Wrapper") || nombre.contains("Storage") {
                otras.append(nombre)
            }
        }
        l.append("")
        l.append("CoreUI classes in total: " + String(todasCoreUI.count))
        l.append("Other CoreUI writing-related classes: " + (otras.isEmpty ? "none" : otras.sorted().joined(separator: ", ")))
        l.append("")
        l.append("Methods:")
        l.append(contentsOf: detalle)
        let texto = l.joined(separator: "\n")
        guardar(texto)
        return texto
    }

    /// Writes the report and offers Share / Copy
    static func presentar(from presenter: UIViewController) {
        let alerta = UIAlertController(title: "CoreUI check", message: "Looking for the classes that write Assets.car…", preferredStyle: .alert)
        presenter.present(alerta, animated: true)
        let device = UIDevice.current
        let dispositivo = device.model + " · " + device.systemName + " " + device.systemVersion
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
        let archivo = docs.appendingPathComponent("CoreUI-check.txt")
        DispatchQueue.global(qos: .userInitiated).async {
            let texto = reporte(dispositivo: dispositivo) { parcial in
                try? parcial.write(to: archivo, atomically: true, encoding: .utf8)
            }
            let generador = texto.contains("  YES  CSIGenerator") && texto.contains("  YES  CUIMutableCommonAssetStorage")
            DispatchQueue.main.async {
                alerta.dismiss(animated: true) {
                    let fin = UIAlertController(title: "CoreUI check",
                                                message: (generador ? "This iPad HAS the classes that write Assets.car." : "The writing classes were not all found (see the report).")
                                                    + "\nSend the report (CoreUI-check.txt) to Claude to build the on-device icon compiler.",
                                                preferredStyle: .alert)
                    fin.addAction(UIAlertAction(title: "Share report", style: .default) { _ in
                        let hoja = UIActivityViewController(activityItems: [archivo], applicationActivities: nil)
                        hoja.popoverPresentationController?.sourceView = presenter.view
                        hoja.popoverPresentationController?.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
                        presenter.present(hoja, animated: true)
                    })
                    fin.addAction(UIAlertAction(title: "Copy text", style: .default) { _ in UIPasteboard.general.string = texto })
                    fin.addAction(UIAlertAction(title: "Close", style: .cancel))
                    presenter.present(fin, animated: true)
                }
            }
        }
    }
}


/// fork 2.35: the app icon's asset catalog made on this device (no Mac, no actool)
enum ForkOnDeviceIcon {
    /// Compiles Config/AppIcon.png into Config/AssetCatalog. Returns the problem (nil when it worked) and the log.
    static func compile(_ project: NXProject) -> (problem: String?, log: String) {
        let root: URL = project.url as URL
        let iconURL = ForkAssetCatalog.iconURL(root)
        guard let image = UIImage(contentsOfFile: iconURL.path)?.cgImage else {
            return ("There is no Config/AppIcon.png yet: use Set App Icon first.", "")
        }
        let folder = ForkAssetCatalog.folder(root)
        let log = NSMutableArray()
        let problem: String? = ForkCarWriter.compileAppIcon(image, intoFolder: folder.path, log: log)
        if problem == nil, let hash = ForkAssetCatalog.sha256(of: iconURL) {
            try? hash.write(to: folder.appendingPathComponent("source.sha256"), atomically: true, encoding: .utf8)
        }
        let lines: [String] = log.compactMap { $0 as? String }
        return (problem, lines.joined(separator: "\n"))
    }

    /// Compiles in the background and shows the result with the report
    static func compileAndShow(_ project: NXProject, from presenter: UIViewController, done: @escaping () -> Void) {
        let espera = UIAlertController(title: "Compile Icon", message: "Writing Assets.car on this device…", preferredStyle: .alert)
        presenter.present(espera, animated: true)
        DispatchQueue.global(qos: .userInitiated).async {
            let result = compile(project)
            DispatchQueue.main.async {
                espera.dismiss(animated: true) {
                    let ok = result.problem == nil
                    let message: String = ok
                        ? "Assets.car is ready in Config/AssetCatalog, made on this device. The next .ipa you export carries it."
                        : "It could not be made here: " + (result.problem ?? "") + "\nSet App Icon still compiles it on your Mac."
                    let fin = UIAlertController(title: ok ? "Icon Compiled" : "Icon Not Compiled", message: message, preferredStyle: .alert)
                    fin.addAction(UIAlertAction(title: "Copy Report", style: .default) { _ in UIPasteboard.general.string = result.log })
                    fin.addAction(UIAlertAction(title: "OK", style: .cancel))
                    presenter.present(fin, animated: true)
                    done()
                }
            }
        }
    }
}
