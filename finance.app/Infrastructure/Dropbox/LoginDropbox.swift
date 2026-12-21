//
//  LoginDropbox.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import CryptoKit
import Foundation

/// Uma tentativa de login: o endereço da página do Dropbox e a conferência da volta.
///
/// Usa PKCE, que dispensa a "App secret": o app inventa um segredo para cada login,
/// manda só o resumo dele na ida e o mostra na hora de trocar o código pelo acesso.
nonisolated struct LoginDropbox: Sendable {
    /// Só identifica o app; não é segredo.
    static let appKey = "0211fpbhtg2mmye"
    static let esquema = "db-\(appKey)"
    /// Igual, letra por letra, ao que está em "Redirect URIs" no site do Dropbox.
    static let retorno = "\(esquema)://2/token"
    
    /// O segredo desta tentativa.
    let verificador: String
    /// Volta igual na resposta: prova que ela é deste login.
    let estado: String
    
    init(verificador: String = Self.sortear(), estado: String = Self.sortear()) {
        self.verificador = verificador
        self.estado = estado
    }
    
    var endereco: URL {
        let campos = [("client_id", Self.appKey),
                      ("response_type", "code"),
                      ("redirect_uri", Self.retorno),
                      ("code_challenge", desafio),
                      ("code_challenge_method", "S256"),
                      // Sem isto, o acesso acabaria em 4 horas e pediria outro login.
                      ("token_access_type", "offline"),
                      ("state", estado)]
        
        return URL(string: "https://www.dropbox.com/oauth2/authorize?" + Formulario.texto(campos))!
    }
    
    /// O código que o Dropbox devolve no endereço de volta.
    func codigo(em volta: URL) throws -> String {
        let itens = URLComponents(url: volta, resolvingAgainstBaseURL: false)?.queryItems ?? []
        
        func valor(_ nome: String) -> String? {
            itens.first { $0.name == nome }?.value
        }
        
        guard valor("state") == estado else {
            throw ErroDropbox.respostaInvalida
        }
        
        if let erro = valor("error") {
            throw erro == "access_denied"
                ? ErroDropbox.negado
                : ErroDropbox.recusado(valor("error_description") ?? erro)
        }
        
        guard let codigo = valor("code"), !codigo.isEmpty else {
            throw ErroDropbox.respostaInvalida
        }
        
        return codigo
    }
    
    // MARK: - PKCE
    
    private var desafio: String {
        Self.base64URL(Data(SHA256.hash(data: Data(verificador.utf8))))
    }
    
    /// 32 bytes sorteados, em 43 letras: o mínimo que o PKCE aceita.
    static func sortear() -> String {
        base64URL(SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) })
    }
    
    private static func base64URL(_ dados: Data) -> String {
        dados.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

/// Campos no formato "a=1&b=2".
nonisolated enum Formulario {
    private static let livres = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
    
    static func texto(_ campos: [(nome: String, valor: String)]) -> String {
        campos
            .map { "\($0.nome)=\($0.valor.addingPercentEncoding(withAllowedCharacters: livres) ?? "")" }
            .joined(separator: "&")
    }
}
