//
//  Logger+Infrastructure.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import OSLog

extension Logger {
    /// Um subsistema para o app inteiro: no Console do Mac, filtre por ele.
    nonisolated static let subsistema = Bundle.main.bundleIdentifier ?? "finance.app"
    
    /// Permissão, montagem e agendamento dos avisos.
    nonisolated static let avisos = Logger(subsystem: subsistema, category: "Avisos")
    
    /// Geração dos lançamentos das despesas recorrentes.
    nonisolated static let recorrencias = Logger(subsystem: subsistema, category: "Recorrencias")
    
    /// Leituras do banco feitas pelas telas de categoria.
    nonisolated static let categorias = Logger(subsystem: subsistema, category: "Categorias")
    
    /// Gravações no banco.
    nonisolated static let dados = Logger(subsystem: subsistema, category: "Dados")
}
