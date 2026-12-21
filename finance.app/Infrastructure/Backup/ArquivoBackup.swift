//
//  ArquivoBackup.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import CoreTransferable
import SwiftData
import UniformTypeIdentifiers

/// A cópia completa como arquivo para o ShareLink. Só é gerada quando alguém
/// compartilha: lê o banco no MainActor e grava o JSON fora dele.
nonisolated struct ArquivoBackup: Transferable {
    let nome: String
    let container: ModelContainer
    
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { arquivo in
            let copia = try await MainActor.run {
                try Backup(de: arquivo.container.mainContext)
            }
            
            // Daqui em diante, fora do main thread: só tipos de valor.
            let dados = try Backup.codificar(copia)
            let url = URL.temporaryDirectory.appending(path: arquivo.nome)
            try dados.write(to: url, options: .atomic)
            
            return SentTransferredFile(url)
        }
    }
}
