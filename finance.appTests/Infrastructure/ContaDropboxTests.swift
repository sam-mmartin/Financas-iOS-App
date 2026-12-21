//
//  CofreDeTeste.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

/// Guarda os segredos na memória.
nonisolated final class CofreDeTeste: CofreDeSegredos, @unchecked Sendable {
    private let trava = NSLock()
    private var itens: [Chaveiro.Item: Data] = [:]
    
    func ler(_ item: Chaveiro.Item) throws -> Data? {
        trava.withLock { itens[item] }
    }
    
    func guardar(_ dados: Data, em item: Chaveiro.Item) throws {
        trava.withLock { itens[item] = dados }
    }
    
    func apagar(_ item: Chaveiro.Item) throws {
        trava.withLock { itens[item] = nil }
    }
}

/// Faz o papel do Dropbox: devolve as respostas na ordem e anota os pedidos.
actor ServidorDeTeste {
    private var respostas: [(codigo: Int, corpo: String)]
    private(set) var pedidos: [URLRequest] = []
    
    init(_ respostas: [(codigo: Int, corpo: String)]) {
        self.respostas = respostas
    }
    
    func responder(_ pedido: URLRequest) throws -> (Data, URLResponse) {
        pedidos.append(pedido)
        
        guard !respostas.isEmpty, let url = pedido.url else {
            throw URLError(.notConnectedToInternet)
        }
        
        let resposta = respostas.removeFirst()
        
        return (Data(resposta.corpo.utf8),
                HTTPURLResponse(url: url, statusCode: resposta.codigo, httpVersion: nil, headerFields: nil)!)
    }
    
    func corpo(_ indice: Int) -> String {
        String(decoding: pedidos[indice].httpBody ?? Data(), as: UTF8.self)
    }
}

@Suite struct ContaDropboxTests {
    private static let permissoes = "account_info.read files.content.read files.content.write"
    private static let entrada = (codigo: 200, corpo: """
        {"access_token": "uso-1", "expires_in": 14400, "refresh_token": "renova/1", \
        "scope": "\(permissoes)", "token_type": "bearer"}
        """)
    private static let renovada = (codigo: 200, corpo: """
        {"access_token": "uso-2", "expires_in": 14400, "token_type": "bearer"}
        """)
    
    private let cofre = CofreDeTeste()
    private let inicio = dia(2026, 12, 21)
    
    private func conta(_ servidor: ServidorDeTeste, agora: Date? = nil) -> ContaDropbox {
        let agora = agora ?? inicio
        
        return ContaDropbox(cofre: cofre,
                            enviar: { try await servidor.responder($0) },
                            agora: { agora })
    }
    
    @Test func entraEUsaOTokenRecebido() async throws {
        let servidor = ServidorDeTeste([Self.entrada])
        let conta = conta(servidor)
        let login = LoginDropbox(verificador: "segredo")
        #expect(try await !conta.conectada())
        
        try await conta.entrar(codigo: "c1", login: login)
        
        #expect(try await conta.conectada())
        #expect(try await conta.token() == "uso-1")
        #expect(await servidor.pedidos.count == 1)
        
        let corpo = await servidor.corpo(0)
        #expect(corpo.contains("grant_type=authorization_code&code=c1&code_verifier=segredo"))
        #expect(corpo.contains("client_id=\(LoginDropbox.appKey)"))
    }
    
    /// Reabrir o app perde o token da memória; o Chaveiro basta para pedir outro.
    @Test func renovaDepoisDeReabrirOApp() async throws {
        try cofre.guardar(Data("renova/1".utf8), em: .acessoDropbox)
        let servidor = ServidorDeTeste([Self.renovada])
        
        #expect(try await conta(servidor).token() == "uso-2")
        #expect(await servidor.corpo(0).contains("grant_type=refresh_token&refresh_token=renova%2F1"))
    }
    
    @Test func semLoginNaoVaiARede() async {
        let servidor = ServidorDeTeste([])
        
        await #expect(throws: ErroDropbox.semLogin) {
            try await conta(servidor).token()
        }
        #expect(await servidor.pedidos.isEmpty)
    }
    
    @Test func acessoRevogadoEsqueceOLogin() async throws {
        try cofre.guardar(Data("renova/1".utf8), em: .acessoDropbox)
        let servidor = ServidorDeTeste([(400, #"{"error": "invalid_grant", "error_description": "revoked"}"#)])
        let conta = conta(servidor)
        
        await #expect(throws: ErroDropbox.loginExpirou) {
            try await conta.token()
        }
        #expect(try await !conta.conectada())
    }
    
    /// Uma falha passageira não pode desconectar o aparelho.
    @Test func falhaPassageiraMantemOLogin() async throws {
        try cofre.guardar(Data("renova/1".utf8), em: .acessoDropbox)
        let conta = conta(ServidorDeTeste([(503, "")]))
        
        await #expect(throws: ErroDropbox.foraDoAr(503)) {
            try await conta.token()
        }
        await #expect(throws: URLError.self) {
            try await conta.token()
        }
        #expect(try await conta.conectada())
    }
    
    @Test func loginSemPermissaoDeArquivosNaoEntra() async throws {
        let servidor = ServidorDeTeste([(200, """
            {"access_token": "a", "expires_in": 14400, "refresh_token": "r", "scope": "account_info.read"}
            """)])
        let conta = conta(servidor)
        
        await #expect(throws: ErroDropbox.semPermissao) {
            try await conta.entrar(codigo: "c1", login: LoginDropbox())
        }
        #expect(try await !conta.conectada())
    }
    
    @Test func sairAvisaODropboxEEsquece() async throws {
        let servidor = ServidorDeTeste([Self.entrada, (200, "null")])
        let conta = conta(servidor)
        try await conta.entrar(codigo: "c1", login: LoginDropbox())
        
        try await conta.sair()
        
        #expect(try await !conta.conectada())
        let saida = try #require(await servidor.pedidos.last)
        #expect(saida.url?.path() == "/2/auth/token/revoke")
        #expect(saida.value(forHTTPHeaderField: "Authorization") == "Bearer uso-1")
    }
    
    @Test func saiMesmoSemInternet() async throws {
        try cofre.guardar(Data("renova/1".utf8), em: .acessoDropbox)
        let conta = conta(ServidorDeTeste([]))
        
        try await conta.sair()
        
        #expect(try await !conta.conectada())
    }
    
    @Test func tokenVencidoEhTrocado() async throws {
        let relogio = RelogioDeTeste(inicio)
        let servidor = ServidorDeTeste([Self.entrada, Self.renovada])
        let conta = ContaDropbox(cofre: cofre,
                                 enviar: { try await servidor.responder($0) },
                                 agora: { relogio.agora })
        try await conta.entrar(codigo: "c1", login: LoginDropbox())
        
        relogio.avancar(3 * 3600)
        #expect(try await conta.token() == "uso-1")
        
        relogio.avancar(3600 - 60)              // falta 1 minuto: já troca
        #expect(try await conta.token() == "uso-2")
    }
}

nonisolated final class RelogioDeTeste: @unchecked Sendable {
    private let trava = NSLock()
    private var data: Date
    
    init(_ data: Date) {
        self.data = data
    }
    
    var agora: Date {
        trava.withLock { data }
    }
    
    func avancar(_ segundos: TimeInterval) {
        trava.withLock { data += segundos }
    }
}
