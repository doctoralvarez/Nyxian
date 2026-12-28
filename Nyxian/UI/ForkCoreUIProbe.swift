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
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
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
        "/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI",
        "/System/Library/PrivateFrameworks/CoreThemeDefinition.framework/CoreThemeDefinition"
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

    /// The whole report (text)
    static func reporte() -> String {
        var l: [String] = []
        let device = UIDevice.current
        l.append("CoreUI check — Nyxian fork, \(Date())")
        l.append("\(device.model) · \(device.systemName) \(device.systemVersion)")
        for m in marcos {
            let h = dlopen(m, RTLD_NOW)
            l.append((h != nil ? "loaded  " : "MISSING ") + m)
        }
        var resumen: [String] = []
        var detalle: [String] = []
        for nombre in clases {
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
        // other CoreUI classes whose names say they write (Mutable, Generator, Writer)
        var otras: [String] = []
        var cuenta: UInt32 = 0
        if let todas = objc_copyClassList(&cuenta) {
            for i in 0..<Int(cuenta) {
                let nombre = NSStringFromClass(todas[i])
                if (nombre.hasPrefix("CUI") || nombre.hasPrefix("CSI") || nombre.hasPrefix("CTD") || nombre.hasPrefix("TD")),
                   nombre.contains("Mutable") || nombre.contains("Generator") || nombre.contains("Writer") || nombre.contains("Wrapper") || nombre.contains("Storage") {
                    otras.append(nombre)
                }
            }
            free(UnsafeMutableRawPointer(todas))
        }
        l.append("")
        l.append("Other CoreUI writing-related classes: " + (otras.isEmpty ? "none" : otras.sorted().joined(separator: ", ")))
        l.append("")
        l.append("Methods:")
        l.append(contentsOf: detalle)
        return l.joined(separator: "\n")
    }

    /// Writes the report and offers Share / Copy
    static func presentar(from presenter: UIViewController) {
        let alerta = UIAlertController(title: "CoreUI check", message: "Looking for the classes that write Assets.car…", preferredStyle: .alert)
        presenter.present(alerta, animated: true)
        DispatchQueue.global(qos: .userInitiated).async {
            let texto = reporte()
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
            let archivo = docs.appendingPathComponent("CoreUI-check.txt")
            try? texto.write(to: archivo, atomically: true, encoding: .utf8)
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
