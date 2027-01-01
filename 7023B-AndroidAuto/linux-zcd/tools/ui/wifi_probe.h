/* Passive only. Never claim a USB interface, read SSIDs or start a radio. */
#include <glob.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
struct wifi_probe {
 int present, bound, net;
 char ip[INET_ADDRSTRLEN];
};
static int wifi_hex(const char *dir, const char *name)
{
 char file[512];
 unsigned v;
 if (snprintf(file,sizeof file,"%s/%s",dir,name) >= (int)sizeof file) return -1;
 FILE *fp=fopen(file,"r");
 if(!fp) return -1;
 int ok=fscanf(fp,"%x",&v);
 fclose(fp);
 return ok==1 ? (int)v : -1;
}
static struct wifi_probe wifi_read(const char *root)
{
 struct wifi_probe w={0};
 char path[512];
 glob_t ids={0},drivers={0},nets={0};
 int ids_ok=0,drivers_ok=0,nets_ok=0;
 if(snprintf(path,sizeof path,"%s/*/idVendor",root)>=(int)sizeof path) return w;
 ids_ok=!glob(path,GLOB_NOSORT,NULL,&ids);
 if(ids_ok) {
  for(size_t i=0;i<ids.gl_pathc;i++){
   char *dir=ids.gl_pathv[i];
   *strrchr(dir,'/')=0;
   if(wifi_hex(dir,"idVendor")!=0x2357 || wifi_hex(dir,"idProduct")!=0x012d) continue;
   w.present=1;
   if(snprintf(path,sizeof path,"%s:*/driver",dir)>=(int)sizeof path) break;
   drivers_ok=!glob(path,GLOB_NOSORT,NULL,&drivers);
   if(drivers_ok) w.bound=1;
   if(snprintf(path,sizeof path,"%s:*/net/*",dir)>=(int)sizeof path) break;
   nets_ok=!glob(path,GLOB_NOSORT,NULL,&nets);
   if(nets_ok){
    w.net=1;
    const char *name=strrchr(nets.gl_pathv[0],'/')+1;
    struct ifaddrs *first;
    if(!getifaddrs(&first)){
     for(struct ifaddrs *p=first;p;p=p->ifa_next)
      if(p->ifa_addr && p->ifa_addr->sa_family==AF_INET && !strcmp(p->ifa_name,name))
       inet_ntop(AF_INET,&((struct sockaddr_in *)p->ifa_addr)->sin_addr,w.ip,sizeof w.ip);
     freeifaddrs(first);
    }
   }
   break;
  }
 }
 if(ids_ok) globfree(&ids);
 if(drivers_ok) globfree(&drivers);
 if(nets_ok) globfree(&nets);
 return w;
}
static const char *wifi_status(const struct wifi_probe *w)
{
 if(!w->present) return "T3U not detected";
 if(!w->bound) return "T3U detected / no driver";
 if(!w->net) return "Driver bound / no interface";
 return w->ip[0]?w->ip:"Interface found / no IPv4";
}
