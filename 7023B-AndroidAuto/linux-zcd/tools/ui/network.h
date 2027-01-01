/* Included by the production UI. No networking in the framebuffer thread. */
#define NETDIR "/tmp/zcd-net/"
static char choices[32][34], chosen[34], secret[64], netnote[64];
static int count_wifi, offset_wifi, keyset;
static const char *const keys[]={
 "abcdefghijklmnopqrstuvwxyz012345",
 "ABCDEFGHIJKLMNOPQRSTUVWXYZ6789 -",
 "!\"#$%&'()*+,./:;<=>?@[\\]^_\x60{|}~"
};
static void wipe_pass(void)
{
 volatile char *p=secret;
 for(size_t i=0;i<sizeof secret;i++) p[i]=0;
}
static void net_line(const char *path,char *buf,size_t len)
{
 FILE *f=fopen(path,"r");
 if(!f) return;
 if(fgets(buf,len,f)) buf[strcspn(buf,"\r\n")]=0;
 fclose(f);
}
static int net_request(const char *cmd)
{
 if(!live_ok() || !access(NETDIR "request",F_OK)) return -1;
 int fd=open(NETDIR "new",O_WRONLY|O_CREAT|O_TRUNC|O_NOFOLLOW,0600);
 if(fd<0) return -1;
 int ok=dprintf(fd,"%s\n",cmd)>0;
 if(!strcmp(cmd,"join")) ok=ok && dprintf(fd,"%s\n%s\n",chosen,secret)>0;
 if(close(fd) || !ok || rename(NETDIR "new",NETDIR "request")){
  unlink(NETDIR "new");return -1;
 }
 return 0;
}
static void draw_wifi(void)
{
 char status[80]="Wi-Fi service unavailable",fp[80]="",id[20];
 header("Wi-Fi");
 int ssh=live_ok() && !access(NETDIR "ssh",F_OK);
 if(live_ok()){
  net_line(NETDIR "status",status,sizeof status);
  if(ssh) net_line(NETDIR "fingerprint",fp,sizeof fp);
  FILE *f=fopen(NETDIR "list","r");
  count_wifi=0;
  if(f){
   while(count_wifi<32 && fgets(choices[count_wifi],34,f)){
    char *v=choices[count_wifi]; v[strcspn(v,"\r\n")]=0;
    if(*v) count_wifi++;
   }
   fclose(f);
  }
 }
 if(offset_wifi>=count_wifi) offset_wifi=0;
 zcd_text(&g_cv,24,58,netnote[0]?netnote:status,2,COL_ACCENT);
 zcd_text(&g_cv,492,58,wifi.ip[0]?wifi.ip:wifi_status(&wifi),1,COL_TEXT);
 for(int i=0;i<4 && offset_wifi+i<count_wifi;i++){
  snprintf(id,sizeof id,"net%d",i);
  button(24,90+i*58,544,142+i*58,id,choices[offset_wifi+i],NULL,0);
 }
 if(!count_wifi) zcd_text(&g_cv,36,160,"WPA2 Personal, ASCII names",2,COL_TEXT);
 button(560,90,776,142,"netscan","Scan",NULL,0);
 button(560,148,776,200,"netmore","More",NULL,0);
 button(560,206,776,258,"netoff","Wi-Fi off",NULL,0);
 button(560,264,776,316,"netforget","Forget",NULL,0);
 button(24,326,284,380,"netssh",ssh?"Stop SSH":"Start SSH",NULL,ssh);
 zcd_text(&g_cv,300,340,ssh?"Diagnostics on port 2222":"SSH off by default",2,COL_TEXT);
 zcd_text(&g_cv,24,390,ssh?fp:"Join saves one network. Wi-Fi off stops auto reconnect.",1,COL_TEXT);
}
static void draw_pass(void)
{
 char line[80],id[16];
 header("Wi-Fi password");
 snprintf(line,sizeof line,"%s   %zu / 63",chosen,strlen(secret));
 zcd_text(&g_cv,24,58,line,2,COL_TEXT);
 for(int i=0;keys[keyset][i];i++){
  int x=16+96*(i%8), y=92+60*(i/8);
  char k[2]={keys[keyset][i],0};
  snprintf(id,sizeof id,"key%02d",i);
  button(x,y,x+90,y+54,id,k[0]==' '?"Space":k,NULL,0);
 }
 button(16,338,192,402,"netset",keyset==0?"ABC 6-9":keyset==1?"Symbols":"abc 0-5",NULL,0);
 button(200,338,374,402,"netdel","Delete",NULL,0);
 button(382,338,546,402,"netclear","Clear",NULL,0);
 button(554,338,784,402,"netjoin",strlen(secret)<8?"8+ required":"Save & Join",NULL,strlen(secret)>=8);
}
static void net_action(const char *id)
{
 size_t len=strlen(secret);
 if(g_page==PG_PASS){
  if(!strncmp(id,"key",3)){
   unsigned n=(unsigned)atoi(id+3);
   if(n<strlen(keys[keyset]) && len<63) secret[len]=keys[keyset][n];
  }else if(!strcmp(id,"netdel") && len) secret[len-1]=0;
  else if(!strcmp(id,"netclear")) wipe_pass();
  else if(!strcmp(id,"netset")) keyset=(keyset+1)%3;
  else if(!strcmp(id,"netjoin") && len>=8 && !net_request("join")){
   wipe_pass();back();
  }
  return;
 }
 if(!strcmp(id,"network")){go(PG_WIFI);return;}
 if(g_page!=PG_WIFI) return;
 int confirm=!strcmp(netnote,"Tap Forget again to remove");
 netnote[0]=0;
 if(id[3]>='0' && id[3]<='3'){
  int i=offset_wifi+id[3]-'0';
  if(i<count_wifi){memcpy(chosen,choices[i],sizeof chosen); wipe_pass(); keyset=0; go(PG_PASS);}
 }else if(!strcmp(id,"netmore")) offset_wifi+=4;
 else if(!strcmp(id,"netforget") && !confirm) strcpy(netnote,"Tap Forget again to remove");
 else if(net_request(id+3)) strcpy(netnote,"Busy - try again");
}
