import Foundation

nonisolated enum ErroDropbox: Error, Equatable {
    case semLogin
    case loginExpirou
    case negado
    case semPermissao
    case semEspaco
    /// O outro aparelho gravou depois que este baixou: é preciso baixar de novo.
    case mudouNaNuvem
    case recusado(String)
    case respostaInvalida
    case foraDoAr(Int)
}

nonisolated extension ErroDropbox: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .semLogin:
            "Conecte o Dropbox em Ajustes › Sincronização."
        case .loginExpirou:
            "O acesso ao Dropbox não vale mais. Conecte de novo em Ajustes › Sincronização."
        case .negado:
            "O acesso ao Dropbox não foi permitido."
        case .semPermissao:
            "O app do Dropbox está sem permissão para ler e gravar arquivos. No site do Dropbox, marque files.content.read e files.content.write na aba Permissions, clique em Submit e conecte de novo."
        case .semEspaco:
            "Não há espaço livre no seu Dropbox."
        case .mudouNaNuvem:
            "O arquivo no Dropbox mudou durante a sincronização. Tente de novo."
        case .recusado(let motivo):
            "O Dropbox recusou o pedido: \(motivo)"
        case .respostaInvalida:
            "O Dropbox respondeu de um jeito inesperado. Tente de novo."
        case .foraDoAr(let codigo):
            "O Dropbox está fora do ar ou ocupado (erro \(codigo)). Tente de novo mais tarde."
        }
    }
}
