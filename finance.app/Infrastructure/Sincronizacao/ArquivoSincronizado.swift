//
//  ArquivoSincronizado.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import CryptoKit
import Foundation

/// O arquivo que vai para a nuvem: o backup em JSON, cifrado com AES-GCM.
nonisolated enum ArquivoSincronizado {
    nonisolated enum Erro: Error, Equatable {
        case naoEhDoApp
        case versaoMaisNova
        case codigoErrado
    }
    
    /// Identifica o arquivo sem precisar abri-lo; o último byte é a versão.
    private static let marca = Data("FINSINC".utf8)
    private static let versao: UInt8 = 1
    
    static func cifrar(_ copia: Backup, com chave: ChaveDeSincronizacao) throws -> Data {
        let cabecalho = marca + [versao]
        let caixa = try AES.GCM.seal(try Backup.codificar(copia),
                                     using: chave.simetrica,
                                     authenticating: cabecalho)
        
        guard let cifrado = caixa.combined else {
            throw Erro.naoEhDoApp
        }
        
        return cabecalho + cifrado
    }
    
    /// O AES-GCM também confere o conteúdo: um arquivo cortado, alterado ou aberto com
    /// outro código dá erro, e nunca dados errados.
    static func abrir(_ dados: Data, com chave: ChaveDeSincronizacao) throws -> Backup {
        let cabecalho = Data(dados.prefix(marca.count + 1))
        
        guard cabecalho.count == marca.count + 1, cabecalho.starts(with: marca) else {
            throw Erro.naoEhDoApp
        }
        
        guard cabecalho.last == versao else {
            throw Erro.versaoMaisNova
        }
        
        let json: Data
        
        do {
            let caixa = try AES.GCM.SealedBox(combined: Data(dados.dropFirst(cabecalho.count)))
            json = try AES.GCM.open(caixa, using: chave.simetrica, authenticating: cabecalho)
        } catch {
            throw Erro.codigoErrado
        }
        
        return try Backup.decodificar(json)
    }
}

nonisolated extension ArquivoSincronizado.Erro: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .naoEhDoApp:
            "O arquivo na nuvem não é deste app, ou está danificado."
        case .versaoMaisNova:
            "O arquivo na nuvem foi gravado por uma versão mais nova do app. Atualize o app neste aparelho."
        case .codigoErrado:
            "O código de sincronização não abre o arquivo da nuvem. Confira o código no outro aparelho."
        }
    }
}
