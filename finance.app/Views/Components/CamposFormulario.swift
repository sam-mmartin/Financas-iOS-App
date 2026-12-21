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
    
    var body: some View {
        Button(titulo) {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        }
    }
}

struct AvisoCasasDecimais: View {
    var body: some View {
        Text("Use no máximo duas casas decimais.")
    }
}
