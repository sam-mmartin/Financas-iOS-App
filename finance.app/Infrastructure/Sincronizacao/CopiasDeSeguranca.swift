//
//  CopiasDeSeguranca.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData

/// As cópias feitas antes de cada sincronização que muda o banco. São backups comuns:
/// se algo der errado, uma delas pode ser restaurada na tela Sincronização.
nonisolated struct CopiasDeSeguranca: Sendable {
    nonisolated struct Copia: Identifiable, Equatable, Sendable {
        let arquivo: URL
        let data: Date
        
        var id: URL { arquivo }
    }
    
    private static let prefixo = "antes-de-sincronizar-"
    
    let pasta: URL
    var quantas = 20
    
    @discardableResult
    func guardar(_ copia: Backup, agora: Date = .now, fuso: TimeZone = .current) throws -> URL {
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        
        let arquivo = pasta.appending(path: "\(Self.prefixo)\(Self.carimbo(agora, fuso: fuso)).json")
        try Backup.codificar(copia).write(to: arquivo, options: .atomic)
        
        // Só depois de gravar a nova: nunca fica sem nenhuma.
        for antiga in listar().dropFirst(max(quantas, 1)) {
            try? FileManager.default.removeItem(at: antiga)
        }
        
        return arquivo
    }
    
    /// Da mais recente para a mais antiga. A data está no nome, então a ordem do
    /// nome é a ordem do tempo.
    func listar() -> [URL] {
        let arquivos = (try? FileManager.default.contentsOfDirectory(at: pasta,
                                                                     includingPropertiesForKeys: nil)) ?? []
        
        return arquivos
            .filter { $0.lastPathComponent.hasPrefix(Self.prefixo) }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }
    
    /// As mesmas, com a data de cada uma.
    func comData() -> [Copia] {
        listar().map { arquivo in
            let data = try? arquivo.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
            
            return Copia(arquivo: arquivo, data: data ?? .distantPast)
        }
    }
    
    /// "2026-12-21-124105": sem dois-pontos, que o Finder mostra como barra.
    private static func carimbo(_ data: Date, fuso: TimeZone) -> String {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = fuso
        
        let partes = calendario.dateComponents([.year, .month, .day, .hour, .minute, .second], from: data)
        
        func dois(_ numero: Int?) -> String {
            let texto = String(numero ?? 0)
            return texto.count < 2 ? "0" + texto : texto
        }
        
        return "\(partes.year ?? 0)-\(dois(partes.month))-\(dois(partes.day))"
            + "-\(dois(partes.hour))\(dois(partes.minute))\(dois(partes.second))"
    }
}

extension CopiasDeSeguranca {
    @MainActor
    static var doApp: CopiasDeSeguranca {
        CopiasDeSeguranca(pasta: Banco.configuracaoDoApp.url
            .deletingLastPathComponent()
            .appending(path: "Seguranca", directoryHint: .isDirectory))
    }
}
