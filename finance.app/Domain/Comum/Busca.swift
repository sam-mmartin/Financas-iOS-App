//
//  Busca.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

nonisolated enum Busca {
    /// Espera depois da última tecla antes de refazer a consulta.
    static let pausaPadrao: Duration = .milliseconds(300)
    
    static func termo(_ texto: String) -> String? {
        let termo = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return termo.isEmpty ? nil : termo
    }
    
    /// Quanto esperar antes de aplicar o texto digitado: apagar a busca (ou deixar
    /// só espaços) vale na hora; digitar espera uma pausa.
    static func pausa(para texto: String, padrao: Duration = pausaPadrao) -> Duration {
        termo(texto) == nil ? .zero : padrao
    }
}
