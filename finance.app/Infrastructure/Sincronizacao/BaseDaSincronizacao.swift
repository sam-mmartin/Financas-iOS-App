//
//  BaseDaSincronizacao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData

/// A cópia da última sincronização, guardada neste aparelho. É o ponto de partida da
/// `Juncao`: sem ela, não dá para saber o que foi excluído.
nonisolated struct BaseDaSincronizacao: Sendable {
    let arquivo: URL
    
    init(pasta: URL) {
        arquivo = pasta.appending(path: "sincronizacao-base.json")
    }
    
    /// `nil` quando nunca sincronizou ou quando o arquivo não abre. Nesse caso a
    /// junção só soma, sem excluir nada: o lado seguro do erro.
    func ler() -> Backup? {
        guard let dados = try? Data(contentsOf: arquivo) else {
            return nil
        }
        
        return try? Backup.decodificar(dados)
    }
    
    func gravar(_ copia: Backup) throws {
        try FileManager.default.createDirectory(at: arquivo.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try Backup.codificar(copia).write(to: arquivo, options: .atomic)
    }
    
    /// Não reclama se ela não existe.
    func apagar() throws {
        guard FileManager.default.fileExists(atPath: arquivo.path(percentEncoded: false)) else {
            return
        }
        
        try FileManager.default.removeItem(at: arquivo)
    }
}

extension BaseDaSincronizacao {
    /// Na mesma pasta do banco.
    @MainActor
    static var doApp: BaseDaSincronizacao {
        BaseDaSincronizacao(pasta: Banco.configuracaoDoApp.url.deletingLastPathComponent())
    }
}
