// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.4.16 <0.10.0;

//TODO:
//quando o ganhador sacar o dinheiro, atualizar o valor de collateralNoContrato!!!!! se nao da pra roubar o collateral do amiguinho


// teste git 
contract Aposta {
    struct jogador { 
        address endereco;
        bool collateralNoContrato; //eh verdadeiro depois de pagar o collateral (necessario para fazer a aposta) e antes de sacar ele apos finalizar a aposta
    }

    uint valor; //valor apostado
    uint valorCollateral; //valor do collateral, definido no construtor do contrato em forma de porcentagem do valor apostado
    jogador jogadorUm;
    jogador jogadorDois;
    bool apostaFinalizada;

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

    function realizaSorteio() public {
        require (apostaPronta(), "A aposta nao esta pronta para essa acao!");
        //gerar numero aleatorio o suficiente
        //pagar quem ganhou (subtraido do collateral!!!)
        //talvez implementar devolver o collateral pra quem nao ganhou???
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
