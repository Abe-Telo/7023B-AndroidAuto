/* Run only in the isolated test container. No physical devices required. */
#define main diag_main
#include "../ui/zcd-highlander.c"
#undef main
#include <assert.h>
static void press(const char *name)
{
 render();
 for(int i=0;i<g_nhit;i++){
  struct hit *h=&g_hits[i];
  if(strcmp(name,h->id)) continue;
  int x=(h->x0+h->x1)/2;
  const char *id=hit_at(x,(h->y0+h->y1)/2);
  assert(!strcmp(name,id));
  assert(!action(id,x));
  return;
 }
 fprintf(stderr,"missing %s\n",name);abort();
}
int main(void){
 assert(!access("/.dockerenv",F_OK));
 assert(mkdir(NETDIR,0700)==0);
 zcd_open_mem(&g_cv);pref_defaults();g_host=1;g_page=PG_SETTINGS;
 press("Connections");press("network");assert(g_page==PG_WIFI);
 count_wifi=5;
 for(int i=0;i<5;i++) snprintf(choices[i],34,"Test %d",i);
 press("netmore");press("net0");assert(!strcmp(chosen,"Test 4"));
 assert(g_page==PG_PASS);
 press("key00");press("netdel");assert(!*secret);
 press("key03");press("netclear");assert(!*secret);
 int seen[128]={0};
 for(int s=0;s<3;s++){
  for(int i=0;keys[s][i];i++){
   char id[16];snprintf(id,sizeof id,"key%02d",i);press(id);
   seen[(int)keys[s][i]]=1;
   assert(secret[i]==keys[s][i]);
  }
  press("netclear");press("netset");
 }
 for(int i=32;i<=126;i++) assert(seen[i]);
 for(int i=0;i<7;i++)press("key00");
 press("netjoin");assert(g_page==PG_PASS);
 press("key01");
 /* Only the file handoff runs here, with no real helpers or radio. */
 setenv("ZCD_LIVE_PACKAGE","1",1);g_host=0;
 net_action("netjoin");g_host=1;
 assert(g_page==PG_WIFI && !secret[0]);
 FILE *fp=fopen(NETDIR "request","r");assert(fp);
 char req[128]={0};assert(fread(req,1,127,fp)>0);fclose(fp);
 assert(!strcmp(req,"join\nTest 4\naaaaaaab\n"));
 unlink(NETDIR "request");rmdir(NETDIR);
 press("back");assert(g_page==PG_CONN);
 puts("NETWORK_UI_95_KEYS_OK");
 return 0;
}
