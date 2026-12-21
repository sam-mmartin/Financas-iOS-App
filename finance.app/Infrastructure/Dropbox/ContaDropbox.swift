//
//  ContaDropbox.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// O acesso à conta do Dropbox.
///
/// São duas credenciais: a de renovação, que não vence e fica no Chaveiro, e a de uso,
/// que vale 4 horas, fica só na memória e é trocada sozinha.
actor ContaDropbox {
    typealias Envio = @Sendable (URLRequest) async throws -> (Data, URLResponse)
    
    static let doApp = ContaDropbox(cofre: Chaveiro.doApp)
    
    private nonisolated struct Uso {
        let token: String
        let vence: Date
    }
    
    private nonisolated struct Resposta: Decodable {
        let access_token: String
        let expires_in: Double
        let refresh_token: String?
        let scope: String?
    }
    
    private nonisolated struct Recusa: Decodable {
        let error: String
        let error_description: String?
    }
    
    private static let enderecoDoToken = URL(string: "https://api.dropboxapi.com/oauth2/token")!
    private static let enderecoDaSaida = URL(string: "https://api.dropboxapi.com/2/auth/token/revoke")!
    private static let permissoes: Set<Substring> = ["files.content.read", "files.content.write"]
    /// Renova antes da hora, para não vencer no meio de um envio.
    private static let folga: TimeInterval = 5 * 60
    
    private let cofre: any CofreDeSegredos
    private let enviar: Envio
    private let agora: @Sendable () -> Date
    private var uso: Uso?
    
    init(cofre: any CofreDeSegredos,
         enviar: @escaping Envio = { try await URLSession.shared.data(for: $0) },
         agora: @escaping @Sendable () -> Date = { .now }) {
        self.cofre = cofre
        self.enviar = enviar
        self.agora = agora
    }
    
    func conectada() throws -> Bool {
        try renovacao() != nil
    }
    
    /// Termina o login: troca o código da página pelas credenciais.
    func entrar(codigo: String, login: LoginDropbox) async throws {
        let pedido = agora()
        let resposta = try await pedirToken([("grant_type", "authorization_code"),
                                             ("code", codigo),
                                             ("code_verifier", login.verificador),
                                             ("redirect_uri", LoginDropbox.retorno)])
        
        guard let renovacao = resposta.refresh_token else {
            throw ErroDropbox.respostaInvalida
        }
        
        // Sem esta conferência, o login daria certo e o erro só viria ao sincronizar.
        if let concedidas = resposta.scope,
           !Self.permissoes.isSubset(of: concedidas.split(separator: " ")) {
            throw ErroDropbox.semPermissao
        }
        
        try cofre.guardar(Data(renovacao.utf8), em: .acessoDropbox)
        uso = Uso(token: resposta.access_token, vence: pedido + resposta.expires_in)
    }
    
    /// Um token que vale agora, renovado se preciso.
    func token() async throws -> String {
        guard let renovacao = try renovacao() else {
            throw ErroDropbox.semLogin
        }
        
        if let uso, uso.vence > agora() + Self.folga {
            return uso.token
        }
        
        let novo: Uso
        
        do {
            novo = try await renovar(com: renovacao)
        } catch ErroDropbox.loginExpirou {
            // Só esquece o login que foi recusado, e não outro feito durante a espera.
            if try self.renovacao() == renovacao {
                try esquecer()
            }
            
            throw ErroDropbox.loginExpirou
        }
        
        // A pessoa pode ter saído, ou trocado de conta, enquanto a rede respondia.
        guard try self.renovacao() == renovacao else {
            throw ErroDropbox.semLogin
        }
        
        uso = novo
        
        return novo.token
    }
    
    /// Para quando o Dropbox recusa um token que ainda parecia valer.
    func descartarToken() {
        uso = nil
    }
    
    /// Esquece o login neste aparelho e avisa o Dropbox. O aviso é uma cortesia: sem
    /// internet, a saída acontece do mesmo jeito.
    func sair() async throws {
        let renovacao = try renovacao()
        let usoAntigo = uso
        try esquecer()
        
        guard let renovacao else {
            return
        }
        
        var token = usoAntigo.flatMap { $0.vence > agora() + Self.folga ? $0.token : nil }
        
        if token == nil {
            token = try? await renovar(com: renovacao).token
        }
        
        guard let token else {
            return
        }
        
        var pedido = URLRequest(url: Self.enderecoDaSaida, timeoutInterval: 15)
        pedido.httpMethod = "POST"
        pedido.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await enviar(pedido)
    }
    
    // MARK: - Rede
    
    private func renovar(com renovacao: String) async throws -> Uso {
        let pedido = agora()
        let resposta = try await pedirToken([("grant_type", "refresh_token"),
                                             ("refresh_token", renovacao)])
        
        return Uso(token: resposta.access_token, vence: pedido + resposta.expires_in)
    }
    
    private func pedirToken(_ campos: [(nome: String, valor: String)]) async throws -> Resposta {
        var pedido = URLRequest(url: Self.enderecoDoToken, timeoutInterval: 30)
        pedido.httpMethod = "POST"
        pedido.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        pedido.httpBody = Data(Formulario.texto(campos + [("client_id", LoginDropbox.appKey)]).utf8)
        
        let (dados, resposta) = try await enviar(pedido)
        
        guard let codigo = (resposta as? HTTPURLResponse)?.statusCode else {
            throw ErroDropbox.respostaInvalida
        }
        
        switch codigo {
        case 200:
            guard let lida = try? JSONDecoder().decode(Resposta.self, from: dados) else {
                throw ErroDropbox.respostaInvalida
            }
            
            return lida
            
        case 429, 500...:
            throw ErroDropbox.foraDoAr(codigo)
            
        default:
            guard let recusa = try? JSONDecoder().decode(Recusa.self, from: dados) else {
                throw ErroDropbox.recusado("erro \(codigo)")
            }
            
            throw recusa.error == "invalid_grant"
                ? ErroDropbox.loginExpirou
                : ErroDropbox.recusado(recusa.error_description ?? recusa.error)
        }
    }
    
    // MARK: - Cofre
    
    private func renovacao() throws -> String? {
        try cofre.ler(.acessoDropbox).map { String(decoding: $0, as: UTF8.self) }
    }
    
    private func esquecer() throws {
        uso = nil
        try cofre.apagar(.acessoDropbox)
    }
}
