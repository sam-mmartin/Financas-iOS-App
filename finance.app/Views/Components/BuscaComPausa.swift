//
//  BuscaComPausa.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

/// Campo de busca que só repassa o texto depois de uma pausa na digitação:
/// a lista refaz a consulta uma vez, não a cada tecla. Apagar e tocar em
/// "Buscar" valem na hora.
private struct ModificadorBuscaComPausa: ViewModifier {
    @Binding var aplicado: String
    let prompt: String
    
    @State private var digitado: String
    
    init(aplicado: Binding<String>, prompt: String) {
        _aplicado = aplicado
        self.prompt = prompt
        _digitado = State(initialValue: aplicado.wrappedValue)
    }
    
    func body(content: Content) -> some View {
        content
            .searchable(text: $digitado, prompt: prompt)
            .onSubmit(of: .search) {
                aplicado = digitado
            }
            .task(id: digitado) {
                let pausa = Busca.pausa(para: digitado)
                
                // Uma tecla nova cancela esta tarefa durante a espera: só a última vale.
                if pausa > .zero {
                    guard (try? await Task.sleep(for: pausa)) != nil else {
                        return
                    }
                }
                
                if aplicado != digitado {
                    aplicado = digitado
                }
            }
    }
}

extension View {
    /// `.searchable` com pausa: `texto` só muda quando a pessoa para de digitar.
    func buscaComPausa(_ texto: Binding<String>, prompt: String) -> some View {
        modifier(ModificadorBuscaComPausa(aplicado: texto, prompt: prompt))
    }
}
