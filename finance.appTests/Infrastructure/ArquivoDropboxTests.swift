//
//  ArquivoDropboxTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//


import Foundation
import Testing
@testable import finance_app

/// Devolve as respostas na ordem, com cabeçalhos, e anota os pedidos.
actor RedeDeTeste {
    typealias Resposta = (codigo: Int, cabecalhos: [String: String], corpo: String)
    
    private var respostas: [Resposta]
    private(set) var pedidos: [URLRequest] = []
    
    init(_ respostas: [Resposta]) {
        self.respostas = respostas
    }
    
    func responder(_ pedido: URLRequest) throws -> (Data, URLResponse) {
        pedidos.append(pedido)
        
        guard !respostas.isEmpty, let url = pedido.url else {
            throw URLError(.notConnectedToInternet)
        }
        
        let resposta = respostas.removeFirst()
        
        return (Data(resposta.corpo.utf8),
                HTTPURLResponse(url: url, statusCode: resposta.codigo, httpVersion: nil,
                                headerFields: resposta.cabecalhos)!)
    }
    
    func cabecalho(_ nome: String, do indice: Int) -> String? {
        pedidos[indice].value(forHTTPHeaderField: nome)
    }
}

@Suite struct ArquivoDropboxTests {
    private func arquivo(_ rede: RedeDeTeste, tokens: Int = 1) throws -> ArquivoDropbox {
        let cofre = CofreDeTeste()
        try cofre.guardar(Data("renova".utf8), em: .acessoDropbox)
        
        let servidor = ServidorDeTeste((1...tokens).map {
            (200, #"{"access_token": "uso-\#($0)", "expires_in": 14400}"#)
        })
        let conta = ContaDropbox(cofre: cofre, enviar: { try await servidor.responder($0) })
        
        return ArquivoDropbox(conta: conta, rede: { try await rede.responder($0) })
    }
    
    private func recusa(_ codigo: Int, _ resumo: String) -> RedeDeTeste.Resposta {
        (codigo, [:], #"{"error_summary": "\#(resumo)", "error": {".tag": "outro"}}"#)
    }
    
    /// O que foi pedido ao Dropbox, já lido do JSON.
    private func argumento(_ rede: RedeDeTeste) async throws -> NSDictionary {
        let texto = await rede.cabecalho("Dropbox-API-Arg", do: 0) ?? ""
        return try JSONSerialization.jsonObject(with: Data(texto.utf8)) as? NSDictionary ?? [:]
    }
    
    // MARK: - Baixar
    
    @Test func baixaOArquivoESuaRevisao() async throws {
        let rede = RedeDeTeste([(200, ["Dropbox-API-Result": #"{"name": "financas.sinc", "rev": "a1"}"#], "conteudo")])
        
        let versao = try await arquivo(rede).baixar()
        
        #expect(versao == VersaoNaNuvem(dados: Data("conteudo".utf8), revisao: "a1"))
        #expect(await rede.pedidos[0].url?.absoluteString == "https://content.dropboxapi.com/2/files/download")
        #expect(await rede.cabecalho("Authorization", do: 0) == "Bearer uso-1")
        #expect(try await argumento(rede) == ["path": "/financas.sinc"])
    }
    
    @Test func arquivoQueNaoExisteNaoEhErro() async throws {
        #expect(try await arquivo(RedeDeTeste([recusa(409, "path/not_found/..")])).baixar() == nil)
    }
    
    @Test func semARevisaoNaoAceita() async throws {
        let arquivo = try arquivo(RedeDeTeste([(200, [:], "conteudo")]))
        
        await #expect(throws: ErroDropbox.respostaInvalida) {
            try await arquivo.baixar()
        }
    }
    
    // MARK: - Enviar
    
    @Test func primeiroEnvioSoCria() async throws {
        let rede = RedeDeTeste([(200, [:], "{}")])
        
        try await arquivo(rede).enviar(Data("novo".utf8), sobre: nil)
        
        #expect(await rede.pedidos[0].url?.absoluteString == "https://content.dropboxapi.com/2/files/upload")
        #expect(await rede.pedidos[0].httpBody == Data("novo".utf8))
        #expect(await rede.cabecalho("Content-Type", do: 0) == "application/octet-stream")
        #expect(try await argumento(rede) == ["path": "/financas.sinc",
                                              "mode": [".tag": "add"],
                                              "autorename": false,
                                              "strict_conflict": true,
                                              "mute": true])
    }
    
    @Test func enviosSeguintesExigemARevisao() async throws {
        let rede = RedeDeTeste([(200, [:], "{}")])
        
        try await arquivo(rede).enviar(Data(), sobre: "a1")
        
        #expect(try await argumento(rede)["mode"] as? NSDictionary == [".tag": "update", "update": "a1"])
    }
    
    @Test(arguments: [(409, "path/conflict/file/..", ErroDropbox.mudouNaNuvem),
                      (409, "path/insufficient_space/..", .semEspaco),
                      (409, "path/disallowed_name/..", .recusado("path/disallowed_name/..")),
                      (401, "missing_scope/..", .semPermissao),
                      (429, "too_many_write_operations/..", .foraDoAr(429)),
                      (503, "", .foraDoAr(503))])
    func errosDoEnvio(codigo: Int, resumo: String, esperado: ErroDropbox) async throws {
        let arquivo = try arquivo(RedeDeTeste([recusa(codigo, resumo)]))
        
        await #expect(throws: esperado) {
            try await arquivo.enviar(Data(), sobre: "a1")
        }
    }
    
    // MARK: - Token
    
    @Test func tokenRecusadoEhTrocadoUmaVez() async throws {
        let rede = RedeDeTeste([recusa(401, "expired_access_token/.."), (200, [:], "{}")])
        
        try await arquivo(rede, tokens: 2).enviar(Data(), sobre: nil)
        
        #expect(await rede.cabecalho("Authorization", do: 1) == "Bearer uso-2")
    }
    
    @Test func tokenRecusadoDuasVezesDesiste() async throws {
        let arquivo = try arquivo(RedeDeTeste([recusa(401, "invalid_access_token/.."),
                                               recusa(401, "invalid_access_token/..")]), tokens: 2)
        
        await #expect(throws: ErroDropbox.loginExpirou) {
            try await arquivo.baixar()
        }
    }
}
