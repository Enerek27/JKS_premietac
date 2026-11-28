#ifndef WIDGET_H
#define WIDGET_H

#include <glib.h>
#include <gtk/gtk.h>
#include <gdk/gdk.h>
#include "db.h"


void apply_custom_css(void);

void build_main_ui(GtkApplication *app, gpointer user_data);


#endif 