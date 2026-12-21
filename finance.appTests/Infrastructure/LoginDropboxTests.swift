//
//  LoginDropboxTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct LoginDropboxTests {
    private func campos(_ url: URL) -> [String: String] {
        let itens = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(uniqueKeysWithValues: itens.map { ($0.name, $0.value ?? "") })
    }
    
    /// O par de exemplo da especificação do PKCE (RFC 7636, apêndice B).
    @Test func enderecoLevaOResumoENaoOSegredo() {
        let login = LoginDropbox(verificador: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk",
                                 estado: "abc")
        let campos = campos(login.endereco)
        
        #expect(campos["code_challenge"] == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        #expect(campos["code_challenge_method"] == "S256")
        #expect(campos["client_id"] == LoginDropbox.appKey)
        #expect(campos["redirect_uri"] == "db-\(LoginDropbox.appKey)://2/token")
        #expect(campos["token_access_type"] == "offline")
        #expect(campos["state"] == "abc")
        #expect(!login.endereco.absoluteString.contains(login.verificador))
    }
    
    @Test func cadaLoginTemOsSeusSegredos() {
        let um = LoginDropbox(), outro = LoginDropbox()
        
        #expect(um.verificador.count == 43)
        #expect(um.verificador != outro.verificador)
        #expect(um.estado != outro.estado)
    }
    
    @Test func leOCodigoDaVolta() throws {
        let login = LoginDropbox(estado: "abc")
        let volta = try #require(URL(string: "\(LoginDropbox.retorno)?code=c%2B1&state=abc"))
        
        #expect(try login.codigo(em: volta) == "c+1")
    }
    
    @Test(arguments: [("code=c1&state=outro", ErroDropbox.respostaInvalida),
                      ("code=c1", .respostaInvalida),
                      ("state=abc", .respostaInvalida),
                      ("error=access_denied&state=abc", .negado),
                      ("error=server_error&error_description=falhou&state=abc", .recusado("falhou"))])
    func recusaVoltaRuim(campos: String, esperado: ErroDropbox) throws {
        let volta = try #require(URL(string: "\(LoginDropbox.retorno)?\(campos)"))
        
        #expect(throws: esperado) {
            try LoginDropbox(estado: "abc").codigo(em: volta)
        }
    }
}
