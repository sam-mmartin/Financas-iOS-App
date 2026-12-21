//
//  CamposFormulario.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

struct PickerFormaPagamento: View {
    @Binding private var forma: FormaPagamento
    
    init(forma: Binding<FormaPagamento>) {
        _forma = forma
    }
    
    var body: some View {
        Picker("Forma de pagamento", selection: $forma) {
            ForEach(FormaPagamento.allCases) { forma in
                Label(forma).tag(forma)
            }
        }
    }
}

struct BotaoAbrirAjustes: View {
    private let titulo: String
    
    @Environment(\.openURL) private var openURL
    
    init(_ titulo: String = "Abrir Ajustes") {
        self.titulo = titulo
    }
    
    private var endereco: URL? {
        #if os(iOS)
        return URL(string: UIApplication.openSettingsURLString)
        #else
        return URL(string: "x-apple.systempreferences:")
        #endif
    }
    
    var body: some View {
        Button(titulo) {
            if let endereco {
                openURL(endereco)
            }
        }
    }
}

struct AvisoCasasDecimais: View {
    var body: some View {
        Text("Use no máximo duas casas decimais.")
    }
}
