//
//  GeracaoAoAtivar.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation

/// Quando o app gera as recorrências ao ficar ativo: na primeira ativação e quando
/// o mês corrente é outro que o da última geração bem-sucedida. Fechar a Central de
/// Controle ou um alerta não gera de novo. Uma falha não é registrada, então a
/// próxima ativação tenta outra vez.
nonisolated struct GeracaoAoAtivar: Equatable {
    private(set) var mesGerado: Date?
    
    func precisaGerar(em mes: Mes) -> Bool {
        mesGerado != mes.inicio
    }
    
    mutating func registrar(_ mes: Mes) {
        mesGerado = mes.inicio
    }
}
