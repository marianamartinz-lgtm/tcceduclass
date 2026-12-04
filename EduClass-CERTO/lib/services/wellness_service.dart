class WellnessService {
  static const Map<String,List<String>> responses={
    'estresse': ['Sua rotina pode estar pesada. Separe o que é urgente do que pode esperar e faça uma pausa curta.'],
    'cansaço': ['Se puder, faça uma pausa breve, hidrate-se e retome apenas uma tarefa por vez.'],
    'sobrecarga': ['Você não precisa resolver tudo ao mesmo tempo. Escolha a próxima tarefa pequena e possível.'],
    'ansiedade': ['Tente diminuir o ritmo por alguns minutos: inspire devagar, solte o ar e concentre-se no presente.'],
    'desmotivação': ['Uma tarefa pequena concluída já é progresso. Recomece pelo passo mais simples.'],
    'organização': ['Liste três prioridades para hoje e deixe as demais para depois.'],
    'pausa': ['Uma pausa curta e consciente também faz parte de uma rotina produtiva.'],
  };
  String responseFor(String text){ final lower=text.toLowerCase(); for(final e in responses.entries){if(lower.contains(e.key)) return e.value.first;} return 'Parece que sua rotina está exigente. Escolha uma pequena tarefa, faça uma pausa quando precisar e lembre-se de que pedir ajuda é válido.'; }
}
