// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.4.16 <0.10.0;

//TODO:
//quando o ganhador sacar o dinheiro, atualizar o valor de collateralNoContrato!!!!! se nao da pra roubar o collateral do amiguinho
 
contract Aposta {
    struct jogador { 
        bytes32 commit;
        uint segredo;
        bool reveal;
        uint saldo; // pode sacar
        address endereco;
        bool collateralNoContrato; //eh verdadeiro depois de pagar o collateral (necessario para fazer a aposta) e antes de sacar ele apos finalizar a aposta
    }

    uint valor; //valor apostado
    uint valorCollateral; //valor do collateral, definido no construtor do contrato em forma de porcentagem do valor apostado
    jogador jogadorUm;
    jogador jogadorDois;
    bool apostaFinalizada;
    uint prazo; // limite de tempo p revelar

    constructor (uint quantia, uint porcentagem) {
        require (porcentagem > 0 && porcentagem <= 100, "A porcentagem precisa ser um numero entre 0 e 100!");
        valorCollateral = (quantia * porcentagem) / 100;
        valor = quantia;
        jogadorUm.collateralNoContrato = false;
        jogadorUm.endereco = msg.sender;
        jogadorDois.collateralNoContrato = false;
        jogadorDois.endereco = address(0); //como nao existe endereco nulo (NULL), colocar o endereco 0 serve para identificar que ainda ninguem ocupou jogadorDois
        apostaFinalizada = false;

    }

    function pagarCollateral(uint pagarQuem) public payable{
        require (!apostaFinalizada, "Nao tem como pagar o collateral depois da finalizacao da aposta"); //impedir que o jogador 2 entre no contrato depois que o jogador 1 cancelou a aposta
        require (pagarQuem == 1 || pagarQuem == 2, "A aposta so tem dois jogadores!!");
        require (msg.value == valorCollateral, "Valor errado de collateral");

        if (pagarQuem == 1) {
            require (!jogadorUm.collateralNoContrato, "O collateral desse jogador ja foi pago!");
            jogadorUm.collateralNoContrato = true;
        } else { //considerando que quem pagar o collateral eh o jogador dois
            require (!jogadorDois.collateralNoContrato, "O collateral desse jogador ja foi pago!");
            jogadorDois.collateralNoContrato = true;
            jogadorDois.endereco = msg.sender;
        }
    }


    //seguro contra ataques de reentrancia, verifica (require), muda a flag (collateralNoContrato = false) depois faz o que tem que fazer (paga)
    function sacarCollateral () public {
        require(msg.sender == jogadorUm.endereco || msg.sender == jogadorDois.endereco, "Somente jogadores podem sacar o collateral!");
        require(apostaFinalizada, "A aposta precisa estar finalizada para sacar esse valor!");
        if (msg.sender == jogadorUm.endereco) {
            require (jogadorUm.collateralNoContrato, "Voce ja sacou o collateral!");
            jogadorUm.collateralNoContrato = false;
            payable(msg.sender).transfer(valorCollateral); //deprecated mas nos slides tambem ta assim
        } else {
            require (jogadorDois.collateralNoContrato, "Voce ja sacou o collateral!");
            jogadorDois.collateralNoContrato = false;
            payable(msg.sender).transfer(valorCollateral);
        }
    }

    function apostaPronta() public view returns (bool){ //view pois nao muda variavel nenhuma, talvez isso seja um desperdicio de gas
        return jogadorUm.collateralNoContrato && jogadorDois.collateralNoContrato && !apostaFinalizada;
    }

    function depositoAposta() public payable {
        require(!apostaFinalizada, "Aposta ja acabou!");
        require(msg.value == valor, "valor de aposta incorreto!");
        require(jogadorUm.collateralNoContrato && jogadorDois.collateralNoContrato,
            "Os dois jogadores precisam de ter pago o collateral!"
            );

        if(msg.sender == jogadorUm.endereco){
            require(jogadorUm.saldo == 0, "Ja depositou!");
            jogadorUm.saldo += msg.value;
        } else if (msg.sender == jogadorDois.endereco) {
            require(jogadorDois.saldo == 0, "Ja depositou!");
            jogadorDois.saldo += msg.value;
        } else
            revert("Somente jogadores 1 e 2...");
    }

    function sacarSaldo() public {
        require(apostaFinalizada, "Aposta nao acabou!");

        uint saque;
        if(msg.sender == jogadorUm.endereco){
            saque = jogadorUm.saldo;
            jogadorUm.saldo = 0;
        } else if(msg.sender == jogadorDois.endereco) {
            saque = jogadorDois.saldo;
            jogadorDois.saldo = 0;
        } else {
            revert("Somente jogadores 1 e 2...");
        }

        require(saque > 0, "Sem nada pra sacar..");
        payable(msg.sender).transfer(saque);
    }

    function fazCommit(bytes32 commit) public {
        require(!apostaFinalizada, "Aposta ja acabou!");
        require(commit != bytes32(0), "Commit invalido!");
        require(jogadorUm.saldo == valor && jogadorDois.saldo == valor, 
            "Tem que depositar!");


        if(msg.sender == jogadorUm.endereco){
            require(jogadorUm.collateralNoContrato, "Jogador 1 tem que pagar o collateral!");
            require (jogadorUm.commit == bytes32(0), "O jogador 1 ja fez o commit"); //nao sobreescrever o commit
            jogadorUm.commit = commit;
        } else if (msg.sender == jogadorDois.endereco) {
            require(jogadorDois.collateralNoContrato, "jogador 2 tem que pagar o collateral!");
            require (jogadorDois.commit == bytes32(0), "O jogador 2 ja fez o commit"); //nao sobreescrever o commit
            jogadorDois.commit = commit;
        } else {
            revert("Somente jogadores 1 e 2...");
        }

       if(jogadorUm.commit != bytes32(0) && jogadorDois.commit != bytes32(0))
        prazo = block.timestamp + 1 hours;
    }

    function revela(uint segredo) public {
        require(jogadorDois.endereco != address(0), "Jogador 2 tem que entrar!");
        require(!apostaFinalizada && block.timestamp <= prazo, "Ta fora de prazo!");
        require(jogadorUm.commit != bytes32(0) && jogadorDois.commit != bytes32(0), "Os dois tem que fazer o commit!");

        jogador storage j = jogadorUm;
        if(msg.sender == jogadorDois.endereco) j = jogadorDois;
        require(msg.sender == j.endereco && !j.reveal, "Nao deve revelar!");
        require(keccak256(abi.encodePacked(segredo, msg.sender)) == j.commit, "O segredo ta errado!");

        j.segredo = segredo;
        j.reveal = true;
        if(jogadorUm.reveal && jogadorDois.reveal)
            realizaSorteio();
    }

    function realizaSorteio() public {
        require (apostaPronta(), "A aposta nao esta pronta para essa acao!");
        require(jogadorUm.reveal && jogadorDois.reveal, "Ambos tem que revelar!");

        apostaFinalizada = true;

        uint r = uint(keccak256(abi.encodePacked(jogadorUm.segredo, jogadorDois.segredo)));
        
        if(r % 2 == 0){ // paga quem perdeu
            jogadorUm.saldo += valor;
            if(jogadorDois.saldo >= valor)
                jogadorDois.saldo -= valor;
            else // se ficar negativo vai dar erro
                jogadorDois.saldo = 0;
        } else {
            jogadorDois.saldo += valor;
            if(jogadorUm.saldo >= valor)
                jogadorUm.saldo -= valor;
            else
                jogadorUm.saldo = 0;
        }   
    }

    //se o jogador 1 desistir da aposta antes do jogador 2 entrar, ele consegue pegar o seu collateral de volta
    //isso impede que o collateral fique preso eternamente no contrato caso ninguem queira jogar com o jogador 1
    function cancelaAposta() public {
        require (msg.sender == jogadorUm.endereco, "Somente o criador pode cancelar a aposta");
        require (jogadorDois.endereco == address(0), "Nao e possivel cancelar a aposta uma vez que exista outro jogador");
        require (!apostaFinalizada, "Nao e possivel cancelar a aposta depois que ela for finalizada");

        apostaFinalizada = true; //agora o jogador um pode sacar o collateral (se ja pagou) e impede que o jogador dois entre na aposta depois de cancelada
    }
}
