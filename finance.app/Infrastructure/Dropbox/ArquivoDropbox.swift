//
//  ArquivoDropbox.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// O arquivo da sincronização, na pasta do app no Dropbox.
nonisolated struct ArquivoDropbox: ArquivoNaNuvem {
    static let caminho = "/financas.sinc"
    static let doApp = ArquivoDropbox(conta: .doApp)
    
    private nonisolated struct Download: Encodable {
        let path: String
    }
    
    private nonisolated struct Upload: Encodable {
        nonisolated struct Modo: Encodable {
            nonisolated enum CodingKeys: String, CodingKey {
                case tipo = ".tag"
                case update
            }
            
            let tipo: String
            let update: String?
        }
        
        let path: String
        let mode: Modo
        /// Com `true`, um conflito criaria uma segunda cópia do arquivo em vez de dar erro.
        let autorename = false
        /// Sem isto, "gravar só se for a revisão X" aceitaria alguns casos em que ela mudou.
        let strict_conflict = true
        /// Sem aviso do Dropbox no computador a cada sincronização.
        let mute = true
    }
    
    private nonisolated struct Metadados: Decodable {
        let rev: String
    }
    
    private nonisolated struct Falha: Decodable {
        let error_summary: String
    }
    
    /// Um erro do próprio pedido, como "path/not_found/..".
    private nonisolated struct Recusa: Error {
        let resumo: String
    }
    
    private let conta: ContaDropbox
    private let rede: ContaDropbox.Envio
    
    init(conta: ContaDropbox,
         rede: @escaping ContaDropbox.Envio = { try await URLSession.shared.data(for: $0) }) {
        self.conta = conta
        self.rede = rede
    }
    
    func baixar() async throws -> VersaoNaNuvem? {
        do {
            let (dados, resposta) = try await pedir("download", Download(path: Self.caminho))
            
            // No download, o corpo é o arquivo: os dados sobre ele vêm no cabeçalho.
            guard let cabecalho = resposta.value(forHTTPHeaderField: "Dropbox-API-Result"),
                  let metadados = try? JSONDecoder().decode(Metadados.self, from: Data(cabecalho.utf8)) else {
                throw ErroDropbox.respostaInvalida
            }
            
            return VersaoNaNuvem(dados: dados, revisao: metadados.rev)
        } catch let recusa as Recusa {
            guard recusa.resumo.hasPrefix("path/not_found") else {
                throw ErroDropbox.recusado(recusa.resumo)
            }
            
            return nil
        }
    }
    
    func enviar(_ dados: Data, sobre revisao: String?) async throws {
        let modo = Upload.Modo(tipo: revisao == nil ? "add" : "update", update: revisao)
        
        do {
            _ = try await pedir("upload", Upload(path: Self.caminho, mode: modo), corpo: dados)
        } catch let recusa as Recusa {
            if recusa.resumo.hasPrefix("path/conflict") {
                throw ErroDropbox.mudouNaNuvem
            }
            
            if recusa.resumo.hasPrefix("path/insufficient_space") {
                throw ErroDropbox.semEspaco
            }
            
            throw ErroDropbox.recusado(recusa.resumo)
        }
    }
    
    // MARK: - Rede
    
    private func pedir(_ acao: String,
                       _ argumento: some Encodable,
                       corpo: Data? = nil) async throws -> (Data, HTTPURLResponse) {
        let argumento = String(decoding: try JSONEncoder().encode(argumento), as: UTF8.self)
        var jaRenovou = false
        
        while true {
            var pedido = URLRequest(url: URL(string: "https://content.dropboxapi.com/2/files/\(acao)")!,
                                    timeoutInterval: 60)
            pedido.httpMethod = "POST"
            pedido.httpBody = corpo
            pedido.setValue("Bearer \(try await conta.token())", forHTTPHeaderField: "Authorization")
            pedido.setValue(argumento, forHTTPHeaderField: "Dropbox-API-Arg")
            pedido.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            
            let (dados, resposta) = try await rede(pedido)
            
            guard let resposta = resposta as? HTTPURLResponse else {
                throw ErroDropbox.respostaInvalida
            }
            
            let resumo = (try? JSONDecoder().decode(Falha.self, from: dados))?.error_summary
            
            switch resposta.statusCode {
            case 200:
                return (dados, resposta)
                
            case 401 where resumo?.hasPrefix("missing_scope") == true:
                throw ErroDropbox.semPermissao
                
            case 401 where !jaRenovou:
                // O token pode ter sido cancelado antes da hora: pede outro, uma vez só.
                jaRenovou = true
                await conta.descartarToken()
                
            case 401:
                throw ErroDropbox.loginExpirou
                
            case 409:
                throw Recusa(resumo: resumo ?? "erro 409")
                
            case 429, 500...:
                throw ErroDropbox.foraDoAr(resposta.statusCode)
                
            default:
                throw ErroDropbox.recusado(resumo ?? "erro \(resposta.statusCode)")
            }
        }
    }
}
