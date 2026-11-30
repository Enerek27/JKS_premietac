#include "wifi.h"

#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <unistd.h>

static int client_socket = -1;
static char last_ip[64] = {0};
static int last_port = 0;
static unsigned int connection_id = 0;

static void configure_socket_options(int sock) {
  struct timeval timeout = {.tv_sec = 3, .tv_usec = 0};
  setsockopt(sock, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
  setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));

  int keepalive = 1;
  setsockopt(sock, SOL_SOCKET, SO_KEEPALIVE, &keepalive, sizeof(keepalive));

#ifdef TCP_KEEPIDLE
  int keepidle = 10;
  setsockopt(sock, IPPROTO_TCP, TCP_KEEPIDLE, &keepidle, sizeof(keepidle));
#endif
#ifdef TCP_KEEPINTVL
  int keepintvl = 3;
  setsockopt(sock, IPPROTO_TCP, TCP_KEEPINTVL, &keepintvl, sizeof(keepintvl));
#endif
#ifdef TCP_KEEPCNT
  int keepcnt = 3;
  setsockopt(sock, IPPROTO_TCP, TCP_KEEPCNT, &keepcnt, sizeof(keepcnt));
#endif
#ifdef TCP_NODELAY
  int nodelay = 1;
  setsockopt(sock, IPPROTO_TCP, TCP_NODELAY, &nodelay, sizeof(nodelay));
#endif
}

bool network_connect(const char *ip_address, int port) {
  if (network_is_connected()) {
    printf("NETWORK is connected\n");
    return true;
  }

  if (ip_address == NULL || port <= 0) {
    printf("NETWORK wrong address\n");
    return false;
  }

  int sock = socket(AF_INET, SOCK_STREAM, 0);
  if (sock < 0) {
    perror("NETWORK error in socket\n");
    return false;
  }

  configure_socket_options(sock);

  struct sockaddr_in server_addr;
  memset(&server_addr, 0, sizeof(server_addr));
  server_addr.sin_family = AF_INET;
  server_addr.sin_port = htons(port);

  if (inet_pton(AF_INET, ip_address, &server_addr.sin_addr) <= 0) {
    printf("NETWORK zly format adresy: %s\n", ip_address);
    close(sock);
    return false;
  }

  if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
    printf("NETWORK nepodarilo sa pripojit (%s:%d)\n", ip_address, port);
    close(sock);
    return false;
  }

  client_socket = sock;
  connection_id++;
  snprintf(last_ip, sizeof(last_ip), "%s", ip_address);
  last_port = port;
  printf("NETWORK Uspene pripojene %s:%d\n", ip_address, port);
  return true;
}

static bool send_all(int sock, const char *data, size_t len) {
  size_t total_sent = 0;
  while (total_sent < len) {
    ssize_t bytes_sent =
        send(sock, data + total_sent, len - total_sent, MSG_NOSIGNAL);
    if (bytes_sent < 0) {
      if (errno == EINTR) {
        continue;
      }
      return false;
    }
    if (bytes_sent == 0) {
      return false;
    }
    total_sent += (size_t)bytes_sent;
  }
  return true;
}

bool network_send(const char *data) {
  if (data == NULL) {
    return false;
  }

  if (!network_is_connected()) {
    if (last_ip[0] == '\0' || last_port <= 0 ||
        !network_connect(last_ip, last_port)) {
      printf("NETWORK No connection to server\n");
      return false;
    }
  }

  size_t len = strlen(data);
  if (send_all(client_socket, data, len)) {
    return true;
  }

  printf("NETWORK chyba pri odosielani, skusam reconnect...\n");
  network_disconnect();

  if (last_ip[0] != '\0' && last_port > 0 &&
      network_connect(last_ip, last_port)) {
    if (send_all(client_socket, data, len)) {
      printf("NETWORK reconnect uspesny, data odoslane\n");
      return true;
    }
    network_disconnect();
  }

  return false;
}

void network_disconnect(void) {
    if (client_socket >= 0) {
        close(client_socket);
        client_socket = -1;
        printf("NETWORK odpojene od RP\n");
    }

}

bool network_is_connected(void) { 
    bool ret = (client_socket >= 0);
    return ret;
}

unsigned int network_get_connection_id(void) {
    return connection_id;
}